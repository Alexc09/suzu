import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'analysis_job_service.dart';
import 'android_file_picker_service.dart';
import 'app_language_service.dart';
import 'automatic_backup_service.dart';
import 'backup_folder_service.dart';
import 'battery_service.dart';
import 'car_service.dart';
import 'chord_service.dart';
import 'contrast_service.dart';
import 'effects_service.dart';
import 'file_picker_service.dart';
import 'full_backup_service.dart';
import 'library_chords_service.dart';
import 'library_service.dart';
import 'pigeon_analysis_job_service.dart';
import 'pigeon_app_language_service.dart';
import 'pigeon_backup_folder_service.dart';
import 'pigeon_battery_service.dart';
import 'pigeon_car_service.dart';
import 'pigeon_chord_service.dart';
import 'pigeon_contrast_service.dart';
import 'pigeon_effects_service.dart';
import 'pigeon_full_backup_service.dart';
import 'pigeon_library_chords_service.dart';
import 'pigeon_library_service.dart';
import 'pigeon_player_service.dart';
import 'pigeon_song_lyrics_service.dart';
import 'pigeon_song_file_service.dart';
import 'pigeon_song_restore_service.dart';
import 'pigeon_song_zip_service.dart';
import 'pigeon_sound_levels_service.dart';
import 'pigeon_sound_service.dart';
import 'pigeon_system_service.dart';
import 'pigeon_tag_editor_service.dart';
import 'pigeon_time_to_act_service.dart';
import 'pigeon_trim_service.dart';
import 'player_service.dart';
import 'screen_awake_holds.dart';
import 'screen_awake_service.dart';
import 'song_file_service.dart';
import 'song_lyrics_service.dart';
import 'sound_levels_service.dart';
import 'sound_service.dart';
import 'song_rescue_service.dart';
import 'song_trash_service.dart';
import 'song_restore_service.dart';
import 'song_zip_service.dart';
import 'system_bars_service.dart';
import 'system_service.dart';
import 'tag_editor_service.dart';
import 'time_to_act_service.dart';
import 'trim_service.dart';

/// The music library. Tests override it with a `FakeLibraryService`.
final libraryServiceProvider = Provider<LibraryService>((ref) => PigeonLibraryService());

/// The player. Tests override it with a `FakePlayerService`.
final playerServiceProvider = Provider<PlayerService>((ref) {
  final service = PigeonPlayerService();
  ref.onDispose(service.dispose);
  return service;
});

/// App settings, the export folder and the share sheet. Tests override it
/// with a `FakeSystemService`.
final systemServiceProvider = Provider<SystemService>((ref) => PigeonSystemService());

/// Android's file picker, for backups and playlists.
final filePickerServiceProvider = Provider<FilePickerService>((ref) => AndroidFilePickerService());

/// Files in the backup folder. Tests override it with a `FakeBackupFolderService`.
final backupFolderServiceProvider = Provider<BackupFolderService>(
  (ref) => PigeonBackupFolderService(),
);

/// Backups with all songs in them. Only Android makes them for now. Tests override it with a
/// `FakeFullBackupService`.
final fullBackupServiceProvider = Provider<FullBackupService>((ref) {
  if (defaultTargetPlatform != TargetPlatform.android) return const NoFullBackupService();
  final service = PigeonFullBackupService();
  ref.onDispose(service.dispose);
  return service;
});

/// Songs back from a full backup. Only Android can do it for now. Tests override it with a
/// `FakeSongRestoreService`.
final songRestoreServiceProvider = Provider<SongRestoreService>((ref) {
  if (defaultTargetPlatform != TargetPlatform.android) return const NoSongRestoreService();
  final service = PigeonSongRestoreService();
  ref.onDispose(service.dispose);
  return service;
});

/// The background backup job. Tests override it with a `FakeAutomaticBackupService`.
final automaticBackupServiceProvider = Provider<AutomaticBackupService>(
  (ref) => PigeonAutomaticBackupService(),
);

/// The background song analysis job. Tests override it with a `FakeAnalysisJobService`.
final analysisJobServiceProvider = Provider<AnalysisJobService>((ref) {
  final service = PigeonAnalysisJobService();
  ref.onDispose(service.dispose);
  return service;
});

/// The battery helper's checks and settings screen. Tests override it with a
/// `FakeBatteryService`.
final batteryServiceProvider = Provider<BatteryService>((ref) => PigeonBatteryService());

/// The lyrics on the phone: `.lrc` files next to songs and lyrics in their tags. Tests override
/// it with a `FakeSongLyricsService`.
final songLyricsServiceProvider = Provider<SongLyricsService>((ref) => PigeonSongLyricsService());

/// The sound effects. Tests override it with a `FakeEffectsService`.
final effectsServiceProvider = Provider<EffectsService>((ref) {
  final service = PigeonEffectsService();
  ref.onDispose(service.dispose);
  return service;
});

/// The sound engine's per-output settings. Tests override it with a `FakeSoundService`.
final soundServiceProvider = Provider<SoundService>((ref) {
  final service = PigeonSoundService();
  ref.onDispose(service.dispose);
  return service;
});

/// The levels of the sound that is heard. Only Android measures them for now. Tests override it with
/// a `FakeSoundLevelsService`.
final soundLevelsServiceProvider = Provider<SoundLevelsService>((ref) {
  if (defaultTargetPlatform != TargetPlatform.android) return const NoSoundLevelsService();
  final service = PigeonSoundLevelsService();
  ref.onDispose(service.dispose);
  return service;
});

/// Android's "High contrast text". Tests override it with a `FakeContrastService`.
final contrastServiceProvider = Provider<ContrastService>((ref) {
  final service = PigeonContrastService();
  ref.onDispose(service.dispose);
  return service;
});

/// Whether "High contrast text" is on now; false until the phone has answered.
final highContrastTextProvider = StreamProvider<bool>(
  (ref) => ref.watch(contrastServiceProvider).watchHighContrastText(),
);

/// Android's "Time to take action". Tests override it with a `FakeTimeToActService`.
final timeToActServiceProvider = Provider<TimeToActService>((ref) => PigeonTimeToActService());

/// The language of Android's own texts. Tests override it with a `FakeAppLanguageService`.
final appLanguageServiceProvider = Provider<AppLanguageService>(
  (ref) => PigeonAppLanguageService(),
);

/// Reads and safely changes the tags inside song files. Tests override it with a
/// `FakeTagEditorService`.
final tagEditorServiceProvider = Provider<TagEditorService>((ref) => PigeonTagEditorService());

/// Trim song: cuts a song's file in place, its waveform and preview. Tests override it with a
/// `FakeTrimService`.
final trimServiceProvider = Provider<TrimService>((ref) {
  final service = PigeonTrimService();
  ref.onDispose(service.dispose);
  return service;
});

/// Songs a trim or a tag save left broken. Tests override it with a `FakeSongRescueService`.
final songRescueServiceProvider = Provider<SongRescueService>((ref) => PigeonSongRescueService());

// Delete songs: files go to Android's trash and back. Tests override it with a
// `FakeSongTrashService`.
final songTrashServiceProvider = Provider<SongTrashService>((ref) => PigeonSongTrashService());

/// Android Auto's browse tree and the Bluetooth auto-play switch (milestone 6). Tests override it
/// with a `FakeCarService`.
final carServiceProvider = Provider<CarService>((ref) => PigeonCarService());

/// Export › "Playlist and its songs". Tests override it with a `FakeSongZipService`.
final songZipServiceProvider = Provider<SongZipService>((ref) => PigeonSongZipService());

/// "Save as a song file". Tests override it with a `FakeSongFileService`.
final songFileServiceProvider = Provider<SongFileService>((ref) => PigeonSongFileService());

/// Whether the phone's side of [songFileServiceProvider] is there. The one switch for "Save as a song
/// file": where it is false, no way in shows.
final isSongFileServiceReadyProvider = Provider<bool>((ref) => true);

final screenAwakeServiceProvider = Provider<ScreenAwakeService>(
  (ref) => const WakelockScreenAwakeService(),
);

/// Whoever needs the screen on holds it here, never through [screenAwakeServiceProvider] itself.
final screenAwakeHoldsProvider = Provider<ScreenAwakeHolds>(
  (ref) => ScreenAwakeHolds(ref.watch(screenAwakeServiceProvider)),
);

/// Tests override it with a `FakeSystemBarsService`.
final systemBarsServiceProvider = Provider<SystemBarsService>(
  (ref) => const FlutterSystemBarsService(),
);

/// Works out a song's chords in the background. Tests override it with a `FakeChordService`.
final chordServiceProvider = Provider<ChordService>((ref) {
  final service = PigeonChordService();
  ref.onDispose(service.dispose);
  return service;
});

/// The chords of all songs. Tests override it with a `FakeLibraryChordsService`.
final libraryChordsServiceProvider = Provider<LibraryChordsService>((ref) {
  final service = PigeonLibraryChordsService();
  ref.onDispose(service.dispose);
  return service;
});
