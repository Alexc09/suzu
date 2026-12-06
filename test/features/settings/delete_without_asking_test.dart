import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/settings/delete_without_asking/delete_without_asking_row.dart';
import 'package:music_player/platform/fake_song_trash_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_trash_service.dart';

import '../../core/ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  late FakeSongTrashService trash;

  setUp(() => trash = FakeSongTrashService());

  const title = 'Delete without asking';
  const offSubtitle =
      "Songs go to the phone's trash without a pop-up each time. "
      'Allow this app in Media management (Samsung: Manage media).';
  const onSubtitle = "Songs go to the phone's trash without a pop-up. Undo still brings them back.";

  Future<void> showRow(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [songTrashServiceProvider.overrideWithValue(trash)],
        child: themedApp(
          const Scaffold(body: DeleteWithoutAskingRow()),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool switchValue(WidgetTester tester) => tester.widget<Switch>(find.byType(Switch)).value;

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

  testWidgets('on: the switch is on', (tester) async {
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

  testWidgets('says so when no settings page could be opened', (tester) async {
    trash.canOpenSettings = false;
    await showRow(tester);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(
      find.text(
        "Couldn't open the settings. Open the Settings app and search for Media management "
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
