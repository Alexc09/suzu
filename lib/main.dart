import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/app_overrides.dart';
import 'app/app_version.dart';
import 'app/wiring/start_page.dart';
import 'data/config/tuning_loader.dart';
import 'data/settings/settings_store.dart';
import 'features/library_scan/not_music_folder_hints.dart';
import 'features/settings/credits.dart';
import 'features/settings/app_settings_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Native libraries' (credits.json `licenceFile`) and fonts' licence texts; read only when the
  // page opens.
  LicenseRegistry.addLicense(() => libraryLicenceEntries(rootBundle));
  // Settings, tuning and the folder hints are read once, before the first frame (wiring note 1).
  final store = JsonFileSettingsStore();
  final startup = StartupValues(
    store: store,
    settings: await loadAppSettings(store),
    tuning: await loadTuning(rootBundle),
    appVersion: await loadAppVersion(),
    notMusicFolderHints: await loadNotMusicFolderHints(rootBundle),
    startTab: await loadStartTab(store),
  );
  runApp(
    ProviderScope(
      overrides: appOverrides(startup),
      child: const MusicPlayerApp(),
    ),
  );
}
