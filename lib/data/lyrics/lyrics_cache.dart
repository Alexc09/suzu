import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../clock.dart';
import 'lrc_parser.dart';
import 'lyrics_config.dart';
import 'lyrics_models.dart';
import 'online_lyrics_result.dart';
import 'plain_lyrics_parser.dart';

/// One stored lyrics line, for Search.
@immutable
class StoredLyricLine {
  const StoredLyricLine({required this.songId, required this.text, this.startMs});

  final int songId;
  final String text;

  /// Null for lyrics without timing.
  final int? startMs;

  @override
  bool operator ==(Object other) =>
      other is StoredLyricLine &&
      other.songId == songId &&
      other.text == text &&
      other.startMs == startMs;

  @override
  int get hashCode => Object.hash(songId, text, startMs);

  @override
  String toString() => 'StoredLyricLine($songId, $startMs, "$text")';
}

typedef _StoredLines = ({String signature, List<StoredLyricLine> lines});

/// The default folder: `lyrics/` in the app support folder (not shown to the user, kept until
/// the app is uninstalled or its data cleared).
Future<Directory> defaultLyricsCacheFolder() async =>
    Directory(p.join((await getApplicationSupportDirectory()).path, 'lyrics'));

/// Online lyrics saved on the phone, one JSON file per song: `<folder>/<songId>.json`.
///
/// File fields: `format` (1), `signature` (title, artist and length the lookup used, see
/// [LyricsTrack.signature]), `savedAtMs`, `result` (`synced`, `plain`, `notFound` or
/// `instrumental`), and `text` for found lyrics: LRCLIB's LRC or plain lyrics as sent, or the
/// enhanced LRC made from its Lyricsfile when that has word times. Text is parsed when read,
/// so parser fixes reach old files.
///
/// A file whose signature differs from the song's tags now is a miss (an edited tag looks the
/// song up again). "Not found" is remembered for [LyricsCacheConfig.notFoundRememberDays], with
/// `lookup` ([lookupVersion]): one left by an older way of searching is a miss.
class LyricsCache {
  LyricsCache({
    required this._folder,
    required this._clock,
    this._config = const LyricsCacheConfig(),
    this._gaps = const LyricsGapConfig(),
  });

  final Future<Directory> Function() _folder;
  final Clock _clock;
  final LyricsCacheConfig _config;
  final LyricsGapConfig _gaps;

  static const int formatVersion = 1;

  /// Raise it when the online lookup finds songs it did not find before, so they are asked again.
  /// 2: titles from videos are taken apart (2026-12). Files without it are from before.
  /// 3: songs inside "Film OP Song", by folder, by name and length (2026-12).
  static const int lookupVersion = 4;

  /// Lines per song of every stored found entry, with the entry's signature; built on the first
  /// [storedLinesOf] call, then kept up to date by [saveFound] and [remove].
  Map<int, _StoredLines>? _linesBySong;
  int _changeCount = 0;

  /// The stored result for [track]: [OnlineLyricsFound] or [OnlineLyricsNotFound]; null when
  /// nothing is stored, the tags changed, a "not found" is too old or from an older way of
  /// searching, or the file is damaged.
  Future<OnlineLyricsResult?> read(LyricsTrack track) async {
    final entry = await _readEntry(await _file(track.songId));
    if (entry == null || entry['signature'] != track.signature) return null;
    final savedAtMs = entry['savedAtMs'];
    switch (entry['result']) {
      case 'notFound' || 'instrumental':
        if (savedAtMs is! int || entry['lookup'] != lookupVersion) return null;
        final age = _clock().difference(DateTime.fromMillisecondsSinceEpoch(savedAtMs));
        if (age > Duration(days: _config.notFoundRememberDays)) return null;
        return OnlineLyricsNotFound(isInstrumental: entry['result'] == 'instrumental');
      default:
        final lyrics = _lyricsOf(entry);
        return lyrics == null ? null : OnlineLyricsFound(lyrics);
    }
  }

  /// Saves lyrics found on LRCLIB: [text] is LRC when [isSynced], else plain.
  Future<void> saveFound(LyricsTrack track, {required String text, required bool isSynced}) async {
    final entry = {
      'format': formatVersion,
      'signature': track.signature,
      'savedAtMs': _clock().millisecondsSinceEpoch,
      'result': isSynced ? 'synced' : 'plain',
      'text': text,
    };
    await _write(track.songId, entry);
    _index(track.songId, _linesOf(track.songId, entry));
  }

  Future<void> saveNotFound(LyricsTrack track, {required bool isInstrumental}) async {
    await _write(track.songId, {
      'format': formatVersion,
      'signature': track.signature,
      'savedAtMs': _clock().millisecondsSinceEpoch,
      'result': isInstrumental ? 'instrumental' : 'notFound',
      'lookup': lookupVersion,
    });
    _index(track.songId, null);
  }

  Future<void> remove(int songId) async {
    final file = await _file(songId);
    if (await file.exists()) await file.delete();
    _index(songId, null);
  }

  /// Every line of the stored lyrics (gaps left out) that [read] gives for [tracks], for Search. The
  /// first call reads the folder once; later calls answer from memory.
  Future<List<StoredLyricLine>> storedLinesOf(Iterable<LyricsTrack> tracks) async {
    while (_linesBySong == null) {
      final changesBefore = _changeCount;
      final linesBySong = await _readAllLines();
      // A save or removal while the folder was read may be missing from it: read again.
      if (_changeCount == changesBefore) _linesBySong = linesBySong;
    }
    final linesBySong = _linesBySong!;
    return [
      for (final track in tracks)
        if (linesBySong[track.songId] case final stored? when stored.signature == track.signature)
          ...stored.lines,
    ];
  }

  Future<Map<int, _StoredLines>> _readAllLines() async {
    final linesBySong = <int, _StoredLines>{};
    final folder = await _folder();
    if (!await folder.exists()) return linesBySong;
    await for (final file in folder.list()) {
      final songId = int.tryParse(p.basenameWithoutExtension(file.path));
      if (file is! File || songId == null || p.extension(file.path) != '.json') continue;
      final entry = await _readEntry(file);
      final stored = entry == null ? null : _linesOf(songId, entry);
      if (stored != null) linesBySong[songId] = stored;
    }
    return linesBySong;
  }

  void _index(int songId, _StoredLines? stored) {
    _changeCount++;
    final linesBySong = _linesBySong;
    if (linesBySong == null) return;
    if (stored == null) {
      linesBySong.remove(songId);
    } else {
      linesBySong[songId] = stored;
    }
  }

  /// Null when [entry] holds no lyrics, or no tags they were found for.
  _StoredLines? _linesOf(int songId, Map<String, Object?> entry) {
    final signature = entry['signature'];
    final lyrics = _lyricsOf(entry);
    return lyrics == null || signature is! String
        ? null
        : (signature: signature, lines: _linesIn(songId, lyrics));
  }

  List<StoredLyricLine> _linesIn(int songId, SongLyrics lyrics) => switch (lyrics) {
    SyncedLyrics(:final lines) => [
      for (final line in lines)
        if (!line.isGap) StoredLyricLine(songId: songId, text: line.text, startMs: line.startMs),
    ],
    PlainLyrics(:final lines) => [
      for (final line in lines)
        if (line.isNotEmpty) StoredLyricLine(songId: songId, text: line),
    ],
  };

  SongLyrics? _lyricsOf(Map<String, Object?> entry) {
    final text = entry['text'];
    if (text is! String) return null;
    return switch (entry['result']) {
      'synced' => parseLrc(text, source: LyricsSource.lrclib, gaps: _gaps),
      'plain' => parsePlainLyrics(text, source: LyricsSource.lrclib),
      _ => null,
    };
  }

  Future<File> _file(int songId) async => File(p.join((await _folder()).path, '$songId.json'));

  Future<Map<String, Object?>?> _readEntry(File file) async {
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is Map<String, Object?> && decoded['format'] == formatVersion) return decoded;
      return null;
    } on FormatException {
      return null; // A damaged file is a miss; the next lookup writes a good one over it.
    } on FileSystemException {
      return null; // Removed while being read: a miss.
    }
  }

  Future<void> _write(int songId, Map<String, Object?> entry) async {
    final folder = await _folder();
    await folder.create(recursive: true);
    final file = File(p.join(folder.path, '$songId.json'));
    // Write a temporary file and rename it, so a crash mid-write never leaves half a file.
    final temporary = File('${file.path}.tmp');
    await temporary.writeAsString(jsonEncode(entry), flush: true);
    await temporary.rename(file.path);
  }
}
