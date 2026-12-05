// Dev-only check of on-phone song analysis, for parity and speed tests:
//   flutter build apk --release -t lib/dev_smoke/analysis_main.dart
// Push a list of songs to analyse, one per line as `relativePath + fileName`
// the way MediaStore reports them (e.g. `Music/K-Pop/Example.mp3`), to
//   /sdcard/Android/data/dev.musicplayer.music_player/files/analyse-list.txt
// then open the app. Each result is appended as one JSON line to
// analysis-results.jsonl in the same folder (pull it with adb, then delete
// it). Not part of the app.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../platform/analysis_service.dart';
import '../platform/library_service.dart';
import '../platform/models.dart';
import '../platform/pigeon_analysis_service.dart';
import '../platform/pigeon_library_service.dart';

void main() => runApp(const MaterialApp(home: AnalysisSmokeScreen()));

class AnalysisSmokeScreen extends StatefulWidget {
  const AnalysisSmokeScreen({super.key});

  @override
  State<AnalysisSmokeScreen> createState() => _AnalysisSmokeScreenState();
}

class _AnalysisSmokeScreenState extends State<AnalysisSmokeScreen> {
  static const String _listFile = 'analyse-list.txt';
  static const String _resultsFile = 'analysis-results.jsonl';

  final LibraryService _library = PigeonLibraryService();
  final AnalysisService _analysis = PigeonAnalysisService();
  final List<String> _log = [];

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _run() async {
    try {
      final folder = await getExternalStorageDirectory();
      if (folder == null) throw StateError('No external files folder');
      final list = File('${folder.path}/$_listFile');
      if (!list.existsSync()) {
        _note('no list at ${list.path}');
        return;
      }
      final wanted = [
        for (final line in await list.readAsLines())
          if (line.trim().isNotEmpty) line.trim(),
      ];
      if (!await _library.requestAudioPermission()) {
        _note('audio permission denied');
        return;
      }
      final folders = await _library.listMusicFolders();
      final songs = await _library.scanSongs([for (final f in folders) f.path]);
      final byPath = {for (final s in songs) '${s.relativePath}${s.fileName}': s};
      _note('songs on the phone: ${songs.length}; in the list: ${wanted.length}');
      final out = File('${folder.path}/$_resultsFile').openWrite();
      try {
        for (final (index, path) in wanted.indexed) {
          final song = byPath[path];
          if (song == null) {
            _note('${index + 1}: not on the phone');
            continue;
          }
          out.writeln(jsonEncode(await _analyseOne(song)));
          await out.flush();
        }
      } finally {
        await out.close();
      }
      _note('done');
    } catch (error) {
      _note('error: $error');
    }
  }

  Future<Map<String, Object?>> _analyseOne(SongRecord song) async {
    final watch = Stopwatch()..start();
    try {
      final r = await _analysis.analyseSong(song.mediaStoreId);
      final t = r.timings;
      _note(
        '${song.mediaStoreId}: ${(watch.elapsedMilliseconds / 1000).toStringAsFixed(1)} s',
      );
      return {
        'relativePath': song.relativePath,
        'fileName': song.fileName,
        'styles': [
          for (final s in r.styles) {'label': s.label, 'score': s.score},
        ],
        'vocals': {'hasVocals': r.hasVocals, 'probability': r.voiceProbability},
        'danceability': r.danceability,
        'moods': {
          'happy': r.moodHappy,
          'sad': r.moodSad,
          'relaxed': r.moodRelaxed,
          'aggressive': r.moodAggressive,
        },
        'party': r.party,
        'acoustic': r.acoustic,
        'electronic': r.electronic,
        'instruments': r.instrumentScores,
        'embedding': base64Encode(r.embeddingBytes),
        'timings': {
          'sampleRate': t.sampleRate,
          'audioMs': t.audioDuration.inMilliseconds,
          'patches': t.patchCount,
          'modelLoadMs': t.modelLoad.inMilliseconds,
          'decodeMs': t.decode.inMilliseconds,
          'resampleMelMs': t.resampleAndMel.inMilliseconds,
          'effnetMs': t.effnet.inMilliseconds,
          'headsMs': t.heads.inMilliseconds,
          'callMs': watch.elapsedMilliseconds,
        },
      };
    } on SongAnalysisException catch (error) {
      _note('${song.mediaStoreId}: $error');
      return {
        'relativePath': song.relativePath,
        'fileName': song.fileName,
        'error': '$error',
      };
    }
  }

  void _note(String line) {
    debugPrint('ANALYSIS: $line');
    if (mounted) setState(() => _log.add(line));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analysis smoke test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [for (final line in _log) Text(line)],
      ),
    );
  }
}
