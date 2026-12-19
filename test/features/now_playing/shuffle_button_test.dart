import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/features/now_playing/now_playing_controls.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';

import '../../core/ui_test_kit.dart';
import 'now_playing_test_kit.dart';

/// Now playing's shuffle button, "Tap goes round" (user pick 2026-12-10): its icons, the
/// sparkle's place, and what a screen reader says. The round itself is in
/// test/app/shuffle_wiring_test.dart.
void main() {
  setUpAll(loadAppFonts);

  late RecordingNowPlayingHost host;

  Widget controls(
    ShuffleKind kind, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => ProviderScope(
    overrides: [
      nowPlayingHostProvider.overrideWithValue(host),
      nowPlayingSessionProvider.overrideWithValue(
        NowPlayingSession(listName: 'Late night', shuffleKind: kind),
      ),
    ],
    child: themedApp(
      const Center(
        child: RepaintBoundary(key: _shotKey, child: NowPlayingControls()),
      ),
      brightness: brightness,
      textScale: textScale,
      disableAnimations: true,
    ),
  );

  setUp(() => host = RecordingNowPlayingHost());

  String labelOf(ShuffleKind kind) => switch (kind) {
    ShuffleKind.off => 'Shuffle: Off',
    ShuffleKind.random => 'Shuffle: Shuffle',
    ShuffleKind.similarity => 'Shuffle: Shuffle by similarity',
  };

  Finder button(ShuffleKind kind) => find.bySemanticsLabel(labelOf(kind));

  Rect boxOf(WidgetTester tester, Finder finder) => tester.getRect(finder);

  testWidgets('a screen reader says which kind is on and what a tap does', (tester) async {
    usePhoneWindow(tester);
    final semantics = tester.ensureSemantics();
    const hints = {
      ShuffleKind.off: 'turn on Shuffle',
      ShuffleKind.random: 'change shuffle',
      ShuffleKind.similarity: 'turn shuffle off',
    };
    for (final kind in ShuffleKind.values) {
      await tester.pumpWidget(controls(kind));
      final data = tester.getSemantics(button(kind)).getSemanticsData();
      expect(data.label, labelOf(kind));
      expect(data.flagsCollection.isButton, isTrue);
      expect(
        data.flagsCollection.isToggled,
        kind == ShuffleKind.off ? Tristate.isFalse : Tristate.isTrue,
        reason: '$kind',
      );
      expect(data.customSemanticsActionIds, isNotEmpty, reason: 'tap and long-press hints');
      final actions = [
        for (final id in data.customSemanticsActionIds!) CustomSemanticsAction.getAction(id)!,
      ];
      expect(
        actions.map((a) => (a.action, a.hint)),
        containsAll([
          (SemanticsAction.tap, hints[kind]),
          (SemanticsAction.longPress, 'More ways to shuffle'),
        ]),
      );
    }
    semantics.dispose();
  });

  testWidgets('Shuffle by similarity: smaller arrows down-left, the sparkle in the top-right '
      'corner, clear of the arrows', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(controls(ShuffleKind.similarity));
    final circle = boxOf(tester, button(ShuffleKind.similarity));
    expect(circle.size, const Size.square(48));
    final arrows = find.descendant(
      of: button(ShuffleKind.similarity),
      matching: find.byIcon(AppIcons.shuffle),
    );
    final sparkle = find.descendant(
      of: button(ShuffleKind.similarity),
      matching: find.byIcon(AppIcons.autoAwesome),
    );
    expect(tester.widget<Icon>(arrows).size, 21);
    expect(tester.widget<Icon>(sparkle).size, 13);
    // The arrows' 21 box, centred in the 48 circle, then 3 left and 3 down.
    expect(boxOf(tester, arrows).center - circle.center, const Offset(-3, 3));
    final star = boxOf(tester, sparkle);
    expect(star.top - circle.top, 6);
    expect(circle.right - star.right, 7);
    // Every corner of the sparkle's drawn area is inside the circle. A Material Symbol draws
    // inside its box less 2 of 24 on each side.
    final drawn = star.deflate(star.width * 2 / 24);
    for (final corner in [drawn.topLeft, drawn.topRight, drawn.bottomLeft, drawn.bottomRight]) {
      expect((corner - circle.center).distance, lessThan(24), reason: '$corner');
    }
  });

  testWidgets('Off and Shuffle show the plain 24 arrows, centred, with no sparkle', (tester) async {
    usePhoneWindow(tester);
    for (final kind in [ShuffleKind.off, ShuffleKind.random]) {
      await tester.pumpWidget(controls(kind));
      final arrows = find.descendant(of: button(kind), matching: find.byIcon(AppIcons.shuffle));
      expect(tester.widget<Icon>(arrows).size, 24);
      expect(boxOf(tester, arrows).center, boxOf(tester, button(kind)).center);
      expect(
        find.descendant(of: button(kind), matching: find.byIcon(AppIcons.autoAwesome)),
        findsNothing,
      );
    }
  });

  testWidgets('on changes only the icon: it takes the primary colour', (tester) async {
    usePhoneWindow(tester);
    for (final kind in ShuffleKind.values) {
      await tester.pumpWidget(controls(kind));
      final arrows = find.descendant(of: button(kind), matching: find.byIcon(AppIcons.shuffle));
      final colors = Theme.of(tester.element(arrows)).colorScheme;
      expect(
        tester.widget<Icon>(arrows).color,
        kind == ShuffleKind.off ? colors.onSurface : colors.primary,
      );
    }
  });

  testWidgets('no circle shows while Shuffle or Repeat is pressed or held', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(controls(ShuffleKind.random));
    await tester.pump();
    final shot = find.byKey(_shotKey);
    final untouched = await _pixelsOf(tester, shot);
    for (final pressed in [button(ShuffleKind.random), find.byTooltip('Repeat off')]) {
      final press = await tester.startGesture(tester.getCenter(pressed));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 150));
      expect(await _pixelsOf(tester, shot), untouched, reason: '$pressed');
      await press.cancel();
      await tester.pumpAndSettle();
    }
  });

  for (final variant in themeVariants) {
    for (final kind in ShuffleKind.values) {
      testWidgets('${kind.name} in ${variant.name}', (tester) async {
        usePhoneWindow(tester);
        await tester.pumpWidget(
          controls(kind, brightness: variant.brightness, textScale: variant.textScale),
        );
        await tester.pump();
        expect(button(kind), findsOneWidget);
        await expectAccessibleTapTargets(tester);
        final name = variant.name.replaceAll(RegExp('[ %]+'), '_');
        await expectLater(
          find.byKey(_shotKey),
          matchesGoldenFile('goldens/shuffle_button_${kind.name}_$name.png'),
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}

Future<List<int>> _pixelsOf(WidgetTester tester, Finder finder) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(finder);
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

const _shotKey = ValueKey('shuffle-shot');
