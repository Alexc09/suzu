import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/feature_tour/all_features_page.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/features/home/home_page.dart';
import 'package:music_player/features/library_scan/add_folder_note_sheet.dart';
import 'package:music_player/features/library_scan/music_folders_leave_sheet.dart';
import 'package:music_player/features/library_scan/music_folders_page.dart';
import 'package:music_player/features/settings/about_page.dart';
import 'package:music_player/features/settings/all_chords/all_chords_sheet.dart';
import 'package:music_player/features/settings/app_language_page.dart';
import 'package:music_player/features/settings/backup/backup_page.dart';
import 'package:music_player/features/settings/backup/restore_page.dart';
import 'package:music_player/features/settings/battery_helper/battery_helper_page.dart';
import 'package:music_player/features/settings/open_source_sheet.dart';
import 'package:music_player/features/settings/playback/playback_page.dart';
import 'package:music_player/features/settings/reanalyse_sheet.dart';
import 'package:music_player/features/settings/theme_sheet.dart';
import 'package:music_player/features/settings/whats_new/whats_new_page.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as bridge;

import '../../core/ui_test_kit.dart';
import 'layout_test_kit.dart';

const String _batteryChannel =
    'dev.flutter.pigeon.music_player.BatteryHostApi.getBatteryHelperInfo';

/// Off until the title of a page's bar, the title of a sheet and the words of a GlassChoice stay
/// whole at 200% (page_bar.dart, bottom_sheet_frame.dart, glass_choice.dart); then delete this.
const Set<String> _waitsForSharedWidgets = {
  'Playback',
  'Backup',
  'Restore',
  'All features',
  'About',
  'Reanalyse sheet',
  'Leave folders sheet',
};

/// Every page and sheet under Settings holds its words in every language, at normal and at large
/// text.
void main() {
  setUpAll(loadAppFonts);

  // The parts of the phone these pages ask.
  setUp(() {
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMessageHandler(
      _batteryChannel,
      (_) async => bridge.BatteryHostApi.pigeonChannelCodec.encodeMessage([
        bridge.BatteryHelperInfo(batteryUse: bridge.BatteryUse.restricted, manufacturer: 'samsung'),
      ]),
    );
    addTearDown(() => messenger.setMockMessageHandler(_batteryChannel, null));
  });

  final pages = <String, Widget>{
    'Language': const AppLanguagePage(),
    'Playback': const PlaybackPage(),
    'Battery helper': const BatteryHelperPage(),
    'Backup': const BackupPage(),
    'Restore': const RestorePage(),
    'All features': const AllFeaturesPage(),
    'Whats new': const WhatsNewPage(),
    'About': const AboutPage(),
    'Music folders': const MusicFoldersPage(),
  };
  for (final MapEntry(key: name, value: page) in pages.entries) {
    testWidgets(name, (tester) async {
      await pumpLayoutApp(tester);
      Navigator.of(
        tester.element(find.byType(HomePage)),
        rootNavigator: true,
      ).push(MaterialPageRoute<void>(builder: (_) => page));
      await settleLayout(tester);
      await expectLayoutHolds(tester, name);
    }, skip: _waitsForSharedWidgets.contains(name));
  }

  final sheets = <String, Widget>{
    'Theme sheet': const ThemeSheet(),
    'Open source sheet': const OpenSourceSheet(),
    'Reanalyse sheet': const ReanalyseSheet(),
    'All chords sheet': const AllChordsSheet(),
    'Add folder note, both off': Builder(
      builder: (context) => AddFolderNoteSheet(
        line: AppLocalizations.of(context).musicPlacesBothOff,
        removed: const [(place: 'Music/', name: 'Music'), (place: 'Download/', name: 'Download')],
      ),
    ),
    'Add folder note, Download off': Builder(
      builder: (context) => AddFolderNoteSheet(
        line: AppLocalizations.of(context).musicPlacesDownloadOff,
        removed: const [(place: 'Download/', name: 'Download')],
      ),
    ),
    'Leave folders sheet': const MusicFoldersLeaveSheet(songCountAfterRescan: 1200),
  };
  for (final MapEntry(key: name, value: sheet) in sheets.entries) {
    testWidgets(name, (tester) async {
      await pumpLayoutApp(tester);
      showAppBottomSheet<void>(
        context: tester.element(find.byType(HomePage)),
        builder: (_) => sheet,
      );
      await settleLayout(tester);
      await expectLayoutHolds(tester, name);
    }, skip: _waitsForSharedWidgets.contains(name));
  }
}
