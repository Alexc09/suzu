import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/library_scan/library_scan_service.dart';
import 'package:music_player/features/library_scan/library_scan_state.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_folder_label.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/music_folder_rules.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

void main() {
  late AppDatabase db;
  late FakeLibraryService library;
  late ProviderContainer container;

  final songs = [
    songRecord(1),
    songRecord(2, folder: 'Music/Anime/'),
    songRecord(3, folder: 'Music/Audiobooks/'),
  ];

  setUp(() {
    db = inMemoryDatabase();
    library = FakeLibraryService(songs: songs, isPermissionGranted: true);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(library),
        clockProvider.overrideWithValue(() => DateTime(2026, 12, 4, 12)),
        core.clockProvider.overrideWithValue(core.FixedClock(DateTime(2026, 12, 4, 12))),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pick(List<String> relativeFolders) =>
      container.read(libraryRepositoryProvider).setPickedFolders([
        for (final folder in relativeFolders)
          PickedFolder(
            path: '/storage/emulated/0/${folder.substring(0, folder.length - 1)}',
            relativePath: folder,
          ),
      ]);

  test('a scan keeps only the songs of ticked folders, even under a ticked parent', () async {
    // Music/ is ticked, Music/Audiobooks/ is not: the bridge returns subfolders too.
    await pick(['Music/', 'Music/Anime/']);
    final phases = <LibraryScanPhase>[];

    final outcome = await container
        .read(libraryScanServiceProvider)
        .scanPickedFolders(onPhase: phases.add);

    expect(outcome.report.addedCount, 2);
    expect(outcome.songCount, 2);
    expect(phases, [LibraryScanPhase.findingSongs, LibraryScanPhase.savingChanges]);
    final titles = (await db.select(db.songs).get()).map((s) => s.title);
    expect(titles, unorderedEquals(['Made-up song 1', 'Made-up song 2']));
  });

  test(
    'the view model finishes with the outcome and reports no changes on a second scan',
    () async {
      await pick(['Music/']);
      final scan = container.read(libraryScanProvider.notifier);

      await scan.scan();
      final first = container.read(libraryScanProvider) as LibraryScanFinished;
      expect(first.outcome.hasChanges, isTrue);
      expect(first.songCount, 1);
      expect(first.finishedAt, DateTime(2026, 12, 4, 12));

      await scan.scan();
      final second = container.read(libraryScanProvider) as LibraryScanFinished;
      expect(second.outcome.hasChanges, isFalse);
    },
  );

  test('two scan calls at once run one scan', () async {
    await pick(['Music/']);
    final scan = container.read(libraryScanProvider.notifier);

    await Future.wait([scan.scan(), scan.scan()]);

    expect(library.scannedFolderPaths, hasLength(1));
  });

  test('music access off gives the access-lost state; turning it back on rescans', () async {
    await pick(['Music/']);
    library.isPermissionGranted = false;
    final scan = container.read(libraryScanProvider.notifier);

    await scan.scan();
    expect(container.read(libraryScanProvider), isA<LibraryScanAccessLost>());

    final isOn = await scan.turnAccessBackOn();
    expect(isOn, isTrue);
    expect(library.permissionRequestCount, 1);
    expect(container.read(libraryScanProvider), isA<LibraryScanFinished>());
  });

  test('turning access back on does nothing more when the user says no again', () async {
    library
      ..isPermissionGranted = false
      ..grantsPermissionOnRequest = false;
    await container.read(libraryScanProvider.notifier).scan();

    final isOn = await container.read(libraryScanProvider.notifier).turnAccessBackOn();

    expect(isOn, isFalse);
    expect(container.read(libraryScanProvider), isA<LibraryScanAccessLost>());
  });

  test('where Android asks no more, "Turn it back on" opens its settings', () async {
    final system = FakeSystemService();
    final blocked = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(library),
        systemServiceProvider.overrideWithValue(system),
      ],
    );
    addTearDown(blocked.dispose);
    library
      ..isPermissionGranted = false
      ..isPermissionBlocked = true;

    expect(await blocked.read(libraryScanProvider.notifier).turnAccessBackOn(), isFalse);
    expect(system.appSettingsOpenCount, 1);
  });

  test('the idle state reads the library size', () async {
    await seedSongs(db, [scannedSong(1), scannedSong(2)]);
    container.read(libraryScanProvider);
    await pumpEventQueue();
    expect(container.read(libraryScanProvider), const LibraryScanIdle(songCount: 2));
  });

  test('the count shown with the last scan follows Delete from phone and its Undo', () async {
    await pick(['Music/', 'Music/Anime/']);
    await container.read(libraryScanProvider.notifier).scan();
    final finished = container.read(libraryScanProvider) as LibraryScanFinished;
    expect(finished.songCount, 2);
    final song = (await db.select(db.songs).get()).first.id;
    final repository = container.read(libraryRepositoryProvider);

    await repository.setSongsMissing([song], isMissing: true);
    await pumpEventQueue();
    var state = container.read(libraryScanProvider) as LibraryScanFinished;
    expect(state.songCount, 1, reason: 'Settings said "75 songs" while Library had 78 (round 3)');
    expect(state.finishedAt, finished.finishedAt, reason: 'still the same check');
    expect(state.outcome.hasChanges, finished.outcome.hasChanges);

    await repository.setSongsMissing([song], isMissing: false);
    await pumpEventQueue();
    state = container.read(libraryScanProvider) as LibraryScanFinished;
    expect(state.songCount, 2);
  });

  group('Delete from phone and its Undo during a scan', () {
    late _HeldLibraryService held;

    setUp(() {
      held = _HeldLibraryService(songsNow: [songRecord(1), songRecord(2)]);
      container.dispose();
      container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(held),
          clockProvider.overrideWithValue(() => DateTime(2026, 12, 4, 12)),
        ],
      );
    });

    Future<int> idOf(int mediaStoreId) async => (await (db.select(
      db.songs,
    )..where((s) => s.mediaStoreId.equals(mediaStoreId))).getSingle()).id;
    Future<bool> isHidden(int songId) async =>
        (await container.read(libraryRepositoryProvider).missingSongIds()).contains(songId);

    test('a delete while the scan still lists the file keeps the song hidden', () async {
      await pick(['Music/']);
      await container.read(libraryScanServiceProvider).scanPickedFolders();
      final song = await idOf(2);
      held.hold();
      final scan = container.read(libraryScanServiceProvider).scanPickedFolders();
      await held.listed; // The scan listed the files while song 2 was still on the phone.

      final delete = container.read(libraryRepositoryProvider).setSongsMissing([
        song,
      ], isMissing: true);
      await pumpEventQueue();
      held.release();
      await Future.wait([scan, delete]);

      expect(await isHidden(song), isTrue);
    });

    test('an Undo while the scan lists without the file shows the song again', () async {
      await pick(['Music/']);
      await container.read(libraryScanServiceProvider).scanPickedFolders();
      final song = await idOf(2);
      await container.read(libraryRepositoryProvider).setSongsMissing([song], isMissing: true);
      held
        ..songsNow =
            [songRecord(1)] // Song 2 is in the trash while the scan lists.
        ..hold();
      final scan = container.read(libraryScanServiceProvider).scanPickedFolders();
      await held.listed;

      final undo = container.read(libraryRepositoryProvider).setSongsMissing([
        song,
      ], isMissing: false);
      await pumpEventQueue();
      held.release();
      await Future.wait([scan, undo]);

      expect(await isHidden(song), isFalse);
    });
  });

  test('folder labels', () {
    final top = musicFolderLabel('Music/');
    expect(top.topFolder, 'Music');
    expect(top.subFolders, isEmpty);
    expect(musicFolderLabel('Music/Anime/Openings/').subFolders, ['Anime', 'Openings']);
  });
}

/// Lists [songsNow], and while held waits after listing until released, like a slow scan.
class _HeldLibraryService extends FakeLibraryService {
  _HeldLibraryService({required this.songsNow}) : super(isPermissionGranted: true);

  List<SongRecord> songsNow;
  Completer<void>? _gate;
  Completer<void> _listed = Completer<void>();

  /// Completes once a held scan has listed the files.
  Future<void> get listed => _listed.future;

  void hold() {
    _gate = Completer<void>();
    _listed = Completer<void>();
  }

  void release() => _gate?.complete();

  /// The folders as the phone shows them now (the scan lists them first).
  @override
  Future<List<MusicFolder>> listMusicFolders() =>
      FakeLibraryService(songs: songsNow, isPermissionGranted: true).listMusicFolders();

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async {
    final songs = [
      for (final song in songsNow)
        if (isInPickedFolders(song.path, folderPaths)) song,
    ];
    final gate = _gate;
    if (gate != null) {
      _listed.complete();
      await gate.future;
    }
    return songs;
  }
}
