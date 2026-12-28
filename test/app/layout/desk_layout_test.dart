import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/desk/desk_page.dart';
import 'package:music_player/features/desk/desk_scenes.dart';
import 'package:music_player/features/desk/desk_scenes_sheet.dart';

import '../../core/ui_test_kit.dart';
import '../../features/desk/desk_test_kit.dart';
import 'tools_layout_kit.dart';

/// "Suzu on your desk" and its sheet "Scenes" hold their words in every language, at normal and at
/// large text.
void main() {
  setUpAll(() async {
    await loadAppFonts();
    // The phone's own font on the counter and the old screen: a test would draw boxes, far wider.
    await (FontLoader(
      'monospace',
    )..addFont(rootBundle.load('assets/fonts/RobotoFlex-Variable.ttf'))).load();
  });

  /// The page with the app's own scenes. A screen reader is on, so the buttons stay.
  Future<(ToolsStage, DeskKit)> openDesk(
    WidgetTester tester, {
    Map<String, Object?> saved = const {},
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      accessibleNavigation: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final kit = DeskKit(tester, saved: saved);
    await kit.seed(isPlaying: true);
    final stage = ToolsStage(tester);
    await stage.show(kit.overrides, (context) => unawaited(openDeskPage(context)));
    expect(find.byType(DeskPage), findsOneWidget);
    return (stage, kit);
  }

  testWidgets('the first opening, with the hint', (tester) async {
    final (stage, kit) = await openDesk(tester);
    expect(find.text('Swipe sideways for another scene'), findsOneWidget);
    await stage.check('Desk hint');
    expect(find.text('Swipe sideways for another scene'), findsOneWidget);
    await kit.close();
    stage.expectNoFaults();
  });

  for (final scene in deskScenes.skip(1)) {
    testWidgets('the buttons over the scene ${scene.id}', (tester) async {
      final (stage, kit) = await openDesk(
        tester,
        saved: {'desk.scene': scene.id, 'desk.hintSeen': true},
      );
      expect(find.byTooltip('Choose a scene').hitTestable(), findsOneWidget);
      await stage.check('Desk ${scene.id}');
      await kit.close();
      stage.expectNoFaults();
    });
  }

  testWidgets('the sheet Scenes', (tester) async {
    final (stage, kit) = await openDesk(tester);
    await stage.tap(find.byTooltip('Choose a scene'));
    expect(find.byType(DeskScenesSheet), findsOneWidget);
    await stage.check('Desk scenes sheet');
    await kit.close();
    stage.expectNoFaults();
  });
}
