import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/settings/delete_without_asking_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/delete_without_asking/delete_without_asking_row.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_trash_service.dart';

import '../../core/ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeSongTrashService trash;
  late InMemorySettingsStore settings;

  setUp(() {
    trash = FakeSongTrashService();
    settings = InMemorySettingsStore();
  });

  const title = 'Delete without asking';
  const offSubtitle =
      'Off. Android asks before each delete and each Undo. '
      'Allow this app in Media management (Samsung: Manage media).';
  const onSubtitle = 'Songs go to the phone’s trash without a pop-up. Undo still brings them back.';
  const turnedOnMessage =
      'Delete without asking is on. Deleted songs still go to the phone’s trash.';
  const suzuAsksSubtitle = 'Off. Suzu asks before each delete.';

  Future<void> showRow(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songTrashServiceProvider.overrideWithValue(trash),
          sharedSettingsStoreProvider.overrideWithValue(settings),
        ],
        child: themedApp(
          const Scaffold(body: DeleteWithoutAskingRow()),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool switchValue(WidgetTester tester) =>
      tester.widget<GlassSwitch>(find.byType(GlassSwitch)).value;

  void comeBackToTheApp(WidgetTester tester) {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
  }

  testWidgets('off: the switch is off and says what turning it on does', (tester) async {
    await showRow(tester);

    expect(find.text(title), findsOneWidget);
    expect(find.text(offSubtitle), findsOneWidget);
    expect(switchValue(tester), isFalse);
  });

  testWidgets('allowed in Android before the switch was Suzu\'s own: it is on', (tester) async {
    trash.access = MediaManagementAccess.on;
    await showRow(tester);

    expect(find.text(onSubtitle), findsOneWidget);
    expect(switchValue(tester), isTrue);
  });

  testWidgets('hidden on Android 11 and older, which has no Media management', (tester) async {
    trash.access = MediaManagementAccess.notAvailable;
    await showRow(tester);

    expect(find.text(title), findsNothing);
  });

  testWidgets('a tap opens Android\'s page and the switch follows on return', (tester) async {
    await showRow(tester);

    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(trash.settingsOpenCount, 1);
    expect(switchValue(tester), isFalse, reason: 'only Android turns it on');

    trash.access = MediaManagementAccess.on;
    comeBackToTheApp(tester);
    await tester.pumpAndSettle();
    expect(switchValue(tester), isTrue);
    expect(find.text(onSubtitle), findsOneWidget);
  });

  testWidgets('says it is on after the user allowed it on Android\'s page', (tester) async {
    await showRow(tester);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();

    trash.access = MediaManagementAccess.on;
    comeBackToTheApp(tester);
    await tester.pumpAndSettle();
    expect(find.text(turnedOnMessage), findsOneWidget);
  });

  testWidgets('switching it off and on again stays in Suzu while Android allows it', (
    tester,
  ) async {
    trash.access = MediaManagementAccess.on;
    await showRow(tester);

    await tester.tap(find.byType(GlassSwitch));
    await tester.pumpAndSettle();
    expect(switchValue(tester), isFalse);
    expect(find.text(suzuAsksSubtitle), findsOneWidget);
    expect(settings.saved[DeleteWithoutAskingStore.choiceKey], isFalse);

    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(switchValue(tester), isTrue);
    expect(find.text(onSubtitle), findsOneWidget);
    expect(trash.settingsOpenCount, 0, reason: 'no trip to Android\'s page');
  });

  testWidgets('taken away in Android: off, and a tap leads there again', (tester) async {
    trash.access = MediaManagementAccess.on;
    await showRow(tester);

    trash.access = MediaManagementAccess.off;
    comeBackToTheApp(tester);
    await tester.pumpAndSettle();
    expect(switchValue(tester), isFalse);
    expect(find.text(offSubtitle), findsOneWidget);

    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    expect(trash.settingsOpenCount, 1);
  });

  testWidgets('switched off, then taken away in Android: allowing it there switches it on', (
    tester,
  ) async {
    settings.saved[DeleteWithoutAskingStore.choiceKey] = false;
    await showRow(tester);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();

    trash.access = MediaManagementAccess.on;
    comeBackToTheApp(tester);
    await tester.pumpAndSettle();
    expect(switchValue(tester), isTrue);
  });

  testWidgets('no message when nothing changed, or when the row did not open the page', (
    tester,
  ) async {
    await showRow(tester);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
    comeBackToTheApp(tester);
    await tester.pumpAndSettle();
    expect(find.text(turnedOnMessage), findsNothing);

    trash.access = MediaManagementAccess.on;
    comeBackToTheApp(tester);
    await tester.pumpAndSettle();
    expect(switchValue(tester), isTrue);
    expect(find.text(turnedOnMessage), findsNothing);
  });

  testWidgets('uses the auto_delete icon, lined up with the title like the switch', (tester) async {
    await showRow(tester);
    final icon = find.byType(Icon).first;
    expect(tester.widget<Icon>(icon).icon, AppIcons.autoDelete);
    final titleTop = tester.getTopLeft(find.text(title)).dy;
    // Design `.stg-media`: the icon's tile at, and the switch track 4 px below, the text top; the track is
    // 32 high in the middle of the switch's 48 dp touch box.
    expect(tester.getTopLeft(find.byType(OptionIconTile)).dy, titleTop);
    expect(tester.getTopLeft(find.byType(GlassSwitch)).dy, titleTop + 4 - 8);
  });

  testWidgets('says so when no settings page could be opened', (tester) async {
    trash.canOpenSettings = false;
    await showRow(tester);

    await tester.tap(find.byType(GlassSwitch));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Couldn’t open the settings. Open the Settings app and search for Media management '
        'or Manage media.',
      ),
      findsOneWidget,
    );
  });

  for (final variant in themeVariants) {
    testWidgets('fits and keeps 48 dp targets in ${variant.name}', (tester) async {
      await showRow(tester, brightness: variant.brightness, textScale: variant.textScale);

      expect(tester.takeException(), isNull);
      expect(find.text(offSubtitle), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });
  }
}
