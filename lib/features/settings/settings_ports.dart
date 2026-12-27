import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What Settings needs from other features. Features may not import each other, so lib/app
/// fills these in (from library_scan). The defaults hide the rows that need them.

/// What the "Rescan library" row shows.
enum SettingsScanActivity {
  idle,
  running,
  finishedNoChanges,
  finishedWithChanges,
  accessLost,
  failed,
}

@immutable
class SettingsScanStatus {
  const SettingsScanStatus({required this.activity, this.songCount, this.checkedAt});

  final SettingsScanActivity activity;

  /// Songs in the library, when known.
  final int? songCount;

  /// When the last scan finished, if one finished in this session.
  final DateTime? checkedAt;

  @override
  bool operator ==(Object other) =>
      other is SettingsScanStatus &&
      other.activity == activity &&
      other.songCount == songCount &&
      other.checkedAt == checkedAt;

  @override
  int get hashCode => Object.hash(activity, songCount, checkedAt);
}

final settingsScanStatusProvider = Provider<SettingsScanStatus>(
  (ref) => const SettingsScanStatus(activity: SettingsScanActivity.idle),
);

/// Starts a rescan and says how many new songs it found. Null hides the "Rescan library" row.
final settingsRescanProvider = Provider<Future<void> Function(BuildContext context)?>(
  (ref) => null,
);

/// Builds the Music folders page (library_scan's `MusicFoldersPage`). Null hides the row.
final settingsMusicFoldersPageProvider = Provider<WidgetBuilder?>((ref) => null);

/// Builds the page "All features". Null hides the row.
final settingsAllFeaturesPageProvider = Provider<WidgetBuilder?>((ref) => null);

/// Builds the Sound page (sound's `SoundPage`); [showLevelling] scrolls to loudness levelling.
typedef SettingsSoundPageBuilder = Widget Function({required bool showLevelling});

/// The Sound page. Null hides the Sound group.
final settingsSoundPageProvider = Provider<SettingsSoundPageBuilder?>((ref) => null);

/// Opens the sheet "EQ & FX" (sound's `showEffectsSheet`).
final settingsOpenEffectsProvider = Provider<Future<void> Function(BuildContext)?>((ref) => null);

/// The app version, such as "1.1.0", read at start by lib/app. Null when the platform
/// could not say; About then leaves the line out.
final appVersionProvider = Provider<String?>((ref) => null);

/// Tells the background backup job whether to run: [isOn] is automatic backup on with a folder
/// picked. Called after each change on Settings › Backup. lib/app fills it in; the default does
/// nothing.
final automaticBackupScheduleProvider = Provider<Future<void> Function({required bool isOn})>(
  (ref) => ({required bool isOn}) async {},
);

/// Called after a restore (or its undo) wrote the settings file and the database: other features'
/// screens read their saved settings again, and "Analyse chords for all songs" leaves out the songs
/// that have their chords now. lib/app fills it in; the default does nothing.
final settingsRestoredProvider = Provider<void Function()>((ref) => () {});

/// Opens the app's public code in the browser (the "Open the code" button of the open-source
/// sheet), or says that no browser could. Null hides the button. lib/app fills it in.
final openSourceCodeProvider = Provider<VoidCallback?>((ref) => null);

/// Opens the privacy policy in the browser (the "Privacy policy" row of About), or says that no
/// browser could. Null hides the row. lib/app fills it in.
final openPrivacyPolicyProvider = Provider<VoidCallback?>((ref) => null);
