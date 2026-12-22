import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/analysis/analysis_wiring.dart';
import 'package:music_player/app/wiring/start_up_scan.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../data/test_kit.dart';
import 'analysis_job_controller_test.dart' show phoneResult;

/// The phone's files; a scan waits for [gate], and fails with [error].
class _Files extends FakeLibraryService {
  _Files(List<ScannedSong> files)
    : super(
        isPermissionGranted: true,
        songs: [
          for (final file in files)
            SongRecord(
              mediaStoreId: file.mediaStoreId,
              path: file.path,
              relativePath: file.relativePath,
              fileName: file.fileName,
              title: file.title,
              artist: file.artist,
              album: file.album,
              albumArtist: file.albumArtist,
              albumId: file.albumId,
              durationMs: file.durationMs,
              sizeBytes: file.sizeBytes,
              mimeType: file.mimeType,
              dateAddedSec: file.dateAddedSec,
              dateModifiedSec: file.dateModifiedSec,
            ),
        ],
      );

  final gate = Completer<void>();
  Object? error;

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async {
    await gate.future;
    if (error case final error?) throw error;
    return super.scanSongs(folderPaths);
  }
}

/// The app's start with results of the analysis job that waited while it was closed: the job and
/// the start scan, wired as in the app.
void main() {
  late AppDatabase db;
  late FakeAnalysisJobService job;
  late ProviderContainer container;
  late List<int> ids;

  ScannedSong song(int id, String name, {int seconds = 200, int sizeBytes = 4000000}) =>
      scannedSong(
        id,
        fileName: '$name.mp3',
        title: name,
        durationMs: seconds * 1000,
        sizeBytes: sizeBytes,
      );

  setUp(() async {
    db = inMemoryDatabase();
    addTearDown(db.close);
    job = FakeAnalysisJobService(isCharging: true);
    ids = await seedSongs(db, [song(1, 'A'), song(2, 'B', seconds: 100, sizeBytes: 2000000)]);
    // While the app was closed the job analysed the files that have the ids 1 and 2 now.
    await job.start([1, 2], onlyWhileCharging: false);
    job.results[1] = phoneResult('Rock---Indie Rock');
    job.results[2] = phoneResult('Pop---K-pop');
    job
      ..finishNext()
      ..finishNext();
  });

  Future<void> settle() async {
    // The scan is planned in an isolate.
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await pumpEventQueue(times: 50);
  }

  Future<void> openApp(_Files files, {bool areFoldersTicked = true}) async {
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(files),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        soundServiceProvider.overrideWithValue(FakeSoundService()),
        songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
        analysisJobServiceProvider.overrideWithValue(job),
        initialAppSettingsProvider.overrideWithValue(
          const AppSettings(isOnboardingFinished: true, analysisStart: AnalysisStart.now),
        ),
        ...analysisOverrides(),
      ],
    );
    addTearDown(container.dispose);
    if (areFoldersTicked) {
      await container.read(libraryRepositoryProvider).setPickedFolders(const [
        PickedFolder(path: '/storage/emulated/0/Music/Test', relativePath: 'Music/Test/'),
      ]);
    }
    container.read(analysisJobRunnerProvider);
    unawaited(container.read(startUpScanProvider)());
    await settle();
  }

  Future<List<String?>> styles() async => [
    for (final id in ids) (await db.analysisQueries.analysisFor(id))?.style1,
  ];

  test('songs that Android numbered again meanwhile get their own tags', () async {
    final files = _Files([song(2, 'A'), song(1, 'B', seconds: 100, sizeBytes: 2000000)]);
    await openApp(files);
    expect(await styles(), [null, null], reason: 'the scan still runs');
    final progress = container.read(analysisJobControllerProvider).current;
    expect((progress.analysedCount, progress.songCount), (2, 2), reason: 'it shows at once');

    files.gate.complete();
    await settle();
    while (job.finishNext() != null) {}
    await settle();
    expect(await styles(), ['Pop---K-pop', 'Rock---Indie Rock']);
  });

  test('no other way to the results is open while the start scan runs', () async {
    final files = _Files([song(1, 'A'), song(2, 'B', seconds: 100, sizeBytes: 2000000)]);
    await openApp(files);
    final controller = container.read(analysisJobControllerProvider);
    await controller.pause();
    await controller.resume();
    await controller.songsChanged();
    job.setCharging(true);
    await settle();
    expect(job.takeCalls, isEmpty);

    files.gate.complete();
    await settle();
    expect(await styles(), ['Rock---Indie Rock', 'Pop---K-pop']);
    expect(job.waitingResults, isEmpty);
  });

  for (final (name, breakScan) in <(String, void Function(_Files))>[
    ('fails', (files) => files.error = StateError('media store gone')),
    ('has no music access', (files) => files.isPermissionGranted = false),
  ]) {
    test('the results are saved when the start scan $name', () async {
      final files = _Files([song(1, 'A'), song(2, 'B', seconds: 100, sizeBytes: 2000000)]);
      breakScan(files);
      files.gate.complete();
      await openApp(files);
      expect(await styles(), ['Rock---Indie Rock', 'Pop---K-pop']);
      expect(job.waitingResults, isEmpty);
    });
  }

  test('the job goes on when no folder is ticked', () async {
    final files = _Files([song(1, 'A')])..gate.complete();
    await openApp(files, areFoldersTicked: false);
    expect(job.takeCalls, isNotEmpty);
    expect(job.waitingResults, isEmpty);
  });
}
