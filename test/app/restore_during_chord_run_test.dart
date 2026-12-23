import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/app_overrides.dart';
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/library_chords/library_chords_controller.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/app_settings.dart';
import 'package:music_player/features/settings/backup/backup_wiring.dart';
import 'package:music_player/features/settings/backup/restore_actions.dart';
import 'package:music_player/platform/fake_analysis_job_service.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/fake_library_chords_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_playback_settings_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/automatic_backup_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/playback_settings_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/backup/backup_test_kit.dart';
import '../data/chords/library_progressions_kit.dart';
import '../data/test_kit.dart';

/// A backup with chords is restored while "Analyse chords for all songs" runs.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the run goes on with only the songs that still have no chords', () async {
    final oldPhone = BackupPhone();
    addTearDown(oldPhone.close);
    final songs = [for (var i = 1; i <= 5; i++) scannedSong(i, durationMs: 200000)];
    final oldIds = await seedSongs(oldPhone.db, songs);
    for (final id in oldIds.take(4)) {
      await seedChords(oldPhone.db, id, 'C G Am F', model: ChordModel.detailed);
    }

    // Without a playlist the backup would count as empty.
    await seedPlaylist(oldPhone.db, 'Road trip', [oldIds.first]);
    await oldPhone.pickFolder();
    final written = (await oldPhone.service.backUpNow()).written;
    final file = await oldPhone.folder.readFile(written.fileName);

    final db = inMemoryDatabase();
    await seedSongs(db, songs);
    final run = FakeLibraryChordsService();
    final player = FakePlayerService();
    final container = ProviderContainer(
      overrides: [
        ...appOverrides(
          StartupValues(
            store: InMemorySettingsStore(),
            settings: const AppSettings(),
            tuning: const Tuning(),
          ),
        ),
        databaseProvider.overrideWithValue(db),
        libraryChordsServiceProvider.overrideWithValue(run),
        libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
        playerServiceProvider.overrideWithValue(player),
        soundServiceProvider.overrideWithValue(FakeSoundService()),
        effectsServiceProvider.overrideWithValue(FakeEffectsService()),
        backupFolderServiceProvider.overrideWithValue(FakeBackupFolderService()),
        automaticBackupServiceProvider.overrideWithValue(FakeAutomaticBackupService()),
        playbackSettingsServiceProvider.overrideWithValue(FakePlaybackSettingsService()),
        analysisJobServiceProvider.overrideWithValue(FakeAnalysisJobService()),
        backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async => await work()),
      ],
    );
    addTearDown(() async {
      container.dispose();
      player.dispose();
      await db.close();
    });
    final chords = container.read(libraryChordsProvider.notifier);
    await chords.start(ChordModel.detailed, onlyWhileCharging: false);
    expect(run.pending, hasLength(5));

    final outcome = await container
        .read(restoreActionsProvider)
        .restore(await container.read(backupServiceProvider).read(file));
    expect(outcome.addedChordSongs, 4);
    for (var i = 0; i < 200 && run.pending.length > 1; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect([for (final song in run.pending) song.mediaStoreId], [songs.last.mediaStoreId]);
  });
}
