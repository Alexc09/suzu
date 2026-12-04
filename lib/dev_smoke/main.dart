// Dev-only screen for checking the Kotlin bridge on a device:
//   flutter run -t lib/dev_smoke/main.dart
// On start it asks for the permission, lists folders, scans the folders under
// SMOKE_FOLDER (default Music/music-test/; pass --dart-define=SMOKE_FOLDER=
// to scan everything), plays the first song and loads one cover. Buttons check
// the system calls: app settings, export folder picker, saving and sharing.
// Not part of the app.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../platform/library_service.dart';
import '../platform/models.dart';
import '../platform/pigeon_library_service.dart';
import '../platform/pigeon_player_service.dart';
import '../platform/pigeon_system_service.dart';
import '../platform/player_service.dart';
import '../platform/system_service.dart';

void main() => runApp(const MaterialApp(home: SmokeScreen()));

class SmokeScreen extends StatefulWidget {
  const SmokeScreen({super.key});

  @override
  State<SmokeScreen> createState() => _SmokeScreenState();
}

class _SmokeScreenState extends State<SmokeScreen> {
  static const int _artworkSizePx = 300;
  static const int _songsShown = 5;
  static const String _scanPrefix = String.fromEnvironment(
    'SMOKE_FOLDER',
    defaultValue: 'Music/music-test/',
  );

  final LibraryService _library = PigeonLibraryService();
  final PlayerService _player = PigeonPlayerService();
  final SystemService _system = PigeonSystemService();
  static const String _exportStartFolder = 'Music';
  static const List<TextFile> _smokeFiles = [
    TextFile(
      fileName: 'smoke-playlist.m3u8',
      utf8Text: '#EXTM3U\n#EXTINF:180,Smoke test\nMusic/smoke.mp3\n',
    ),
    TextFile(fileName: 'smoke: notes?.txt', utf8Text: 'Bridge smoke test ✓\n'),
  ];
  ExportFolder? _exportFolder;
  final List<String> _log = [];
  StreamSubscription<PlayerState>? _stateSubscription;
  StreamSubscription<SongPlayEvent>? _eventSubscription;
  List<MusicFolder> _folders = [];
  List<SongRecord> _songs = [];
  PlayerState _state = PlayerState.empty;
  Uint8List? _artwork;

  @override
  void initState() {
    super.initState();
    _stateSubscription = _player.states.listen(
      (state) => setState(() => _state = state),
    );
    _eventSubscription = _player.playEvents.listen((event) => _note('$event'));
    unawaited(_runChecks());
  }

  @override
  void dispose() {
    _stateSubscription?.cancel();
    _eventSubscription?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _runChecks() async {
    try {
      final granted = await _library.requestAudioPermission();
      _note('permission granted: $granted');
      if (!granted) return;
      final folders = await _library.listMusicFolders();
      setState(() => _folders = folders);
      _note('folders: ${folders.length}');
      final picked = [
        for (final folder in folders)
          if (folder.relativePath.startsWith(_scanPrefix)) folder,
      ];
      for (final folder in picked) {
        _note('picked ${folder.relativePath} (${folder.songCount})');
      }
      final songs = await _library.scanSongs([
        for (final folder in picked) folder.path,
      ]);
      setState(() => _songs = songs);
      final withDuration = songs
          .where((song) => song.title.isNotEmpty && song.durationMs > 0)
          .length;
      _note('songs: ${songs.length}, with title and duration: $withDuration');
      if (songs.isEmpty) return;
      await _player.setQueue([
        for (final (index, song) in songs.indexed)
          QueueItem.fromSong(songId: index + 1, song: song),
      ]);
      _note('playing: ${songs.first.title}');
      await _loadFirstCover(songs);
    } catch (error) {
      _note('error: $error');
    }
  }

  Future<void> _loadFirstCover(List<SongRecord> songs) async {
    for (final song in songs) {
      final bytes = await _library.loadArtwork(
        song.mediaStoreId,
        _artworkSizePx,
      );
      if (bytes != null) {
        setState(() => _artwork = bytes);
        _note('artwork: ${bytes.length} bytes for "${song.title}"');
        return;
      }
    }
    _note('artwork: no song has a cover');
  }

  Future<void> _runSystemCall(String name, Future<void> Function() call) async {
    try {
      await call();
      _note('$name: done');
    } catch (error) {
      _note('$name error: $error');
    }
  }

  Future<void> _pickFolder() async {
    final folder = await _system.pickExportFolder(
      initialRelativePath: _exportStartFolder,
    );
    setState(() => _exportFolder = folder ?? _exportFolder);
    _note('picked folder: $folder (${folder?.treeUri})');
  }

  Future<void> _saveFiles() async {
    final folder = _exportFolder;
    if (folder == null) {
      _note('save: pick a folder first');
      return;
    }
    final result = await _system.saveTextFiles(folder.treeUri, _smokeFiles);
    _note('saved: ${result.savedFileNames}');
  }

  void _note(String line) {
    debugPrint('SMOKE: $line');
    setState(() => _log.add(line));
  }

  String _clock(int ms) {
    final seconds = ms ~/ 1000;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bridge smoke test')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Player: ${_state.isPlaying ? 'playing' : 'paused'} · '
            'song ${_state.currentIndex + 1}/${_state.queueSongIds.length} · '
            '${_clock(_state.positionMs)} / ${_clock(_state.durationMs)} · '
            'repeat ${_state.repeatMode.name}'
            '${_state.errorMessage == null ? '' : '\nError: ${_state.errorMessage}'}',
          ),
          Row(
            children: [
              IconButton(
                tooltip: 'Previous',
                onPressed: _player.skipToPrevious,
                icon: const Icon(Icons.skip_previous),
              ),
              IconButton(
                tooltip: _state.isPlaying ? 'Pause' : 'Play',
                onPressed: _state.isPlaying ? _player.pause : _player.play,
                icon: Icon(_state.isPlaying ? Icons.pause : Icons.play_arrow),
              ),
              IconButton(
                tooltip: 'Next',
                onPressed: _player.skipToNext,
                icon: const Icon(Icons.skip_next),
              ),
              if (_artwork != null)
                Image.memory(_artwork!, width: 64, height: 64),
            ],
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () =>
                    _runSystemCall('app settings', _system.openAppSettings),
                child: const Text('App settings'),
              ),
              OutlinedButton(
                onPressed: () => _runSystemCall('pick folder', _pickFolder),
                child: const Text('Pick folder'),
              ),
              OutlinedButton(
                onPressed: () => _runSystemCall('save files', _saveFiles),
                child: const Text('Save files'),
              ),
              OutlinedButton(
                onPressed: () => _runSystemCall(
                  'share files',
                  () => _system.shareTextFiles(_smokeFiles),
                ),
                child: const Text('Share files'),
              ),
            ],
          ),
          const Divider(),
          for (final line in _log) Text(line),
          const Divider(),
          Text('Folders (${_folders.length})'),
          for (final folder in _folders)
            Text('${folder.relativePath} (${folder.songCount})'),
          const Divider(),
          Text('Songs (${_songs.length}), first $_songsShown:'),
          for (final song in _songs.take(_songsShown))
            Text('${song.title} · ${_clock(song.durationMs)}'),
        ],
      ),
    );
  }
}
