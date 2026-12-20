import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/app_overrides.dart';
import 'app/app_version.dart';
import 'app/background_backup.dart';
import 'app/wiring/start_page.dart';
import 'data/chords/known_progressions.dart';
import 'data/config/tuning_loader.dart';
import 'data/settings/settings_store.dart';
import 'features/library_scan/not_music_folder_hints.dart';
import 'features/settings/credits.dart';
import 'features/settings/app_settings_view_model.dart';
import 'platform/artwork_cache.dart';
import 'platform/automatic_backup_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  limitDecodedCovers(PaintingBinding.instance.imageCache);
  // Native libraries' (credits.json `licenceFile`) and fonts' licence texts; read only when the
  // page opens.
  LicenseRegistry.addLicense(() => libraryLicenceEntries(rootBundle));
  // A background backup writes the settings file; read it only after one still running ends.
  await waitForBackgroundBackup(PigeonAutomaticBackupService());
  // Settings, tuning and the folder hints are read once, before the first frame (wiring note 1).
  final store = JsonFileSettingsStore();
  final startup = StartupValues(
    store: store,
    settings: await loadAppSettings(store),
    tuning: await loadTuning(rootBundle),
    knownProgressions: await KnownProgressions.load(rootBundle),
    appVersion: await loadAppVersion(),
    notMusicFolderHints: await loadNotMusicFolderHints(rootBundle),
    startTab: await loadStartTab(store),
  );
  runApp(ProviderScope(overrides: appOverrides(startup), child: const MusicPlayerApp()));
}

/// The background backup's entry point: Kotlin's `HeadlessBackupEngine` starts it in an engine
/// with no screen while the app is closed.
@pragma('vm:entry-point')
Future<void> backgroundBackupMain() => runBackgroundBackupEngine();
