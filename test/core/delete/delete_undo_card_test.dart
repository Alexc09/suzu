import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/delete_undo_card.dart';
import 'package:music_player/core/delete/undo_countdown_look.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/theme/app_colors.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/widgets/floating_message.dart';
import 'package:music_player/core/widgets/song_cover.dart';

import '../double_tap.dart';
import '../ui_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  const covers = [
    CoverArt(seedKey: '1', title: 'Paper Lanterns'),
    CoverArt(seedKey: '2', title: 'Night Bus'),
    CoverArt(seedKey: '3', title: 'Quiet Harbour'),
  ];

  late int undoTaps;
  late int timeouts;
  setUp(() {
    undoTaps = 0;
    timeouts = 0;
  });

  Widget slim() => DeleteUndoSlimCard(
    covers: covers.sublist(0, 1),
    title: 'Paper Lanterns',
    count: 1,
    onUndo: () => undoTaps++,
    onTimeout: () => timeouts++,
  );

  Widget timer() => DeleteUndoTimerCard(
    covers: covers,
    title: null,
    count: 3,
    onUndo: () => undoTaps++,
    onTimeout: () => timeouts++,
  );

  Future<void> show(
    WidgetTester tester,
    Widget card, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool disableAnimations = false,
    Duration undoStay = AppMotion.deleteUndoCard,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(padding: const EdgeInsets.all(12), child: card),
        ),
        brightness: brightness,
        textScale: textScale,
        disableAnimations: disableAnimations,
        undoStay: undoStay,
      ),
    );
    await tester.pump(AppMotion.bouncy.settleDuration);
  }

  Finder fill() => find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is UndoFillPainter,
  );

  /// The share of the time used so far, 0 → 1.
  double usedSoFar(WidgetTester tester) =>
      (tester.widget<CustomPaint>(fill()).painter! as UndoFillPainter).elapsed.value;

  /// The wash's rect as drawn now, or null when nothing is filled yet. It is the only drawRect
  /// in primary at 18% on the card.
  Rect? drawnFill(WidgetTester tester) {
    final primary = Theme.of(tester.element(fill())).colorScheme.primary;
    final wash = primary.withValues(alpha: UndoFillPainter.opacity).toARGB32();
    final canvas = TestRecordingCanvas();
    tester.renderObject<RenderBox>(fill()).paint(TestRecordingPaintingContext(canvas), Offset.zero);
    for (final call in canvas.invocations) {
      if (call.invocation.memberName != #drawRect) continue;
      final arguments = call.invocation.positionalArguments;
      if ((arguments[1] as Paint).color.toARGB32() == wash) return arguments[0] as Rect;
    }
    return null;
  }

  testWidgets('Slim: "Deleted", the quoted title, an Undo labelled for TalkBack, and the fill', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(tester, slim());

    expect(find.textContaining('Deleted “Paper Lanterns”', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel('Undo: put back Paper Lanterns'), findsOneWidget);
    expect(fill(), findsOneWidget);

    await tester.tap(find.text('Undo'));
    expect(undoTaps, 1);
    semantics.dispose();
  });

  testWidgets(
    'several songs: "Deleted", "3 songs", "In the trash for 30 days", no ring on the pill; the '
    'card goes after 5 s',
    (tester) async {
      await show(tester, timer());

      expect(AppMotion.deleteUndoCard, const Duration(seconds: 5));
      expect(find.text('Deleted'), findsOneWidget);
      expect(find.text('3 songs'), findsOneWidget);
      expect(find.text('In the trash for 30 days'), findsOneWidget);
      expect(find.bySemanticsLabel('Undo: put back 3 songs'), findsOneWidget);
      expect(fill(), findsOneWidget, reason: 'one countdown, on the card');
      await tester.pump(AppMotion.deleteUndoCard);
      expect(timeouts, 1);
    },
  );

  for (final variant in themeVariants.take(2)) {
    for (final (name, card) in [('Slim', slim), ('Card + timer', timer)]) {
      testWidgets(
        '$name, ${variant.name}: the fill grows left to right over the whole card, primary at 18%, '
        'behind the words and Undo',
        (tester) async {
          await show(tester, card(), brightness: variant.brightness);
          final cardSize = tester.getSize(fill());
          // The fill wraps the whole card, not the pill.
          expect(cardSize.width, greaterThan(tester.getSize(find.text('Undo')).width * 4));
          expect(tester.widget<CustomPaint>(fill()).foregroundPainter, isNull, reason: 'behind');

          final start = usedSoFar(tester);
          final widths = <double>[];
          for (var k = 0; k < 4; k++) {
            await tester.pump(AppMotion.deleteUndoCard * 0.2);
            final rect = drawnFill(tester)!;
            expect(rect.left, 0, reason: 'from the left edge');
            expect(rect.top, 0);
            expect(rect.height, cardSize.height, reason: 'full height, clipped to the corners');
            widths.add(rect.width);
          }
          // Each fifth of the time fills a fifth of the card (show() used [start] already).
          for (var k = 0; k < 4; k++) {
            expect(widths[k] / cardSize.width, closeTo(start + 0.2 * (k + 1), 1e-6), reason: '$k');
          }
        },
      );
    }
  }

  testWidgets('the fill is clipped to the card\'s corners, with a straight front edge', (
    tester,
  ) async {
    await show(tester, timer());
    await tester.pump(AppMotion.deleteUndoCard * 0.5);
    final size = tester.getSize(fill());
    expect(
      tester.renderObject(fill()),
      paints
        ..clipRRect(
          rrect: RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(GlassKind.timedUndo.radius),
          ),
        )
        ..something((method, arguments) => method == #drawRect),
    );
  });

  testWidgets('a longer time to act: the fill and the card take that long', (tester) async {
    const stay = Duration(seconds: 30);
    await show(tester, timer(), undoStay: stay);
    await tester.pump(stay * (0.5 - usedSoFar(tester)));
    expect(drawnFill(tester)!.width / tester.getSize(fill()).width, closeTo(0.5, 0.01));
    await tester.pump(stay * 0.49);
    expect(timeouts, 0);
    await tester.pump(stay * 0.02);
    expect(timeouts, 1);
  });

  testWidgets('the time to act changes while the card shows: the rest takes the new time', (
    tester,
  ) async {
    await show(tester, timer());
    await tester.pump(AppMotion.deleteUndoCard * (0.5 - usedSoFar(tester)));
    const longer = Duration(seconds: 30);
    await show(tester, timer(), undoStay: longer);
    expect(usedSoFar(tester), closeTo(0.5, 0.05), reason: 'the fill does not jump');
    await tester.pump(longer * (0.98 - usedSoFar(tester)));
    expect(timeouts, 0);
    await tester.pump(longer * 0.03);
    expect(timeouts, 1);
  });

  testWidgets('the time waits while a finger is on the card, and runs on with at least 1.2 s', (
    tester,
  ) async {
    await show(tester, timer());
    await tester.pump(const Duration(milliseconds: 4500));

    final finger = await tester.startGesture(tester.getCenter(find.text('3 songs')));
    await tester.pump();
    final heldWidth = drawnFill(tester)!.width;
    await tester.pump(AppMotion.deleteUndoCard * 2);
    expect(timeouts, 0, reason: 'held');
    expect(drawnFill(tester)!.width, heldWidth, reason: 'the fill waits too');

    await finger.up();
    await tester.pump();
    final cardWidth = tester.getSize(fill()).width;
    final leftAfterHold = 1 - AppMotion.undoLeftAfterHold.inMilliseconds / 5000;
    expect(drawnFill(tester)!.width / cardWidth, closeTo(leftAfterHold, 0.01));
    await tester.pump(const Duration(milliseconds: 1100));
    expect(timeouts, 0, reason: 'only 0.5 s was left, it gets 1.2 s');
    await tester.pump(const Duration(milliseconds: 200));
    expect(timeouts, 1);
  });

  testWidgets('a double tap on Undo does not press what the card covered', (tester) async {
    var isShown = true;
    var pressed = 0;
    await show(
      tester,
      StatefulBuilder(
        builder: (_, setState) => SizedBox(
          height: 80,
          child: isShown
              ? Center(
                  child: UndoPill(label: 'Undo', onPressed: () => setState(() => isShown = false)),
                )
              : GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => pressed++),
        ),
      ),
      disableAnimations: true,
    );
    await doubleTap(tester, find.byType(UndoPill));
    expect((isShown, pressed), (false, 0));
  });

  testWidgets('Remove animations: the fill grows in 5 steps, one each second', (tester) async {
    await show(tester, slim(), disableAnimations: true);
    final cardWidth = tester.getSize(fill()).width;
    // From here on, 0.9 s in.
    await tester.pump(AppMotion.deleteUndoCard * (0.18 - usedSoFar(tester)));
    expect(drawnFill(tester), isNull, reason: 'the first second is not over');
    await tester.pump(const Duration(milliseconds: 200));
    expect(drawnFill(tester)!.width / cardWidth, closeTo(0.2, 1e-6));
    await tester.pump(const Duration(milliseconds: 700));
    expect(drawnFill(tester)!.width / cardWidth, closeTo(0.2, 1e-6), reason: 'no gliding');
    await tester.pump(const Duration(milliseconds: 200));
    expect(drawnFill(tester)!.width / cardWidth, closeTo(0.4, 1e-6));
  });

  test('the fill: smooth, or in 5 steps', () {
    double filled(double used, {required bool isStepped}) =>
        UndoFillPainter.filledFraction(used, seconds: 5, isStepped: isStepped);

    expect(filled(0, isStepped: false), 0);
    expect(filled(0.3, isStepped: false), closeTo(0.3, 1e-9));
    expect(filled(1, isStepped: false), 1);
    // 1.5 s of 5 s: one whole second has gone.
    expect(filled(0.3, isStepped: true), closeTo(0.2, 1e-9));
    expect(filled(0.1, isStepped: true), 0, reason: 'the first second is not over');
    expect(filled(1, isStepped: true), 1);
  });

  for (final brightness in Brightness.values) {
    for (final theme in AppThemeChoice.values) {
      test('the words in onSurface keep 4.5:1 on the filled part: $theme, $brightness', () {
        final data = buildAppTheme(theme, brightness);
        final colors = data.colorScheme;
        final card = GlassKind.timedUndo.solidColor(colors, data.extension<AppColors>()!);
        final filled = Color.alphaBlend(
          colors.primary.withValues(alpha: UndoFillPainter.opacity),
          card,
        );
        double contrast(Color a, Color b) {
          final lights = [a.computeLuminance(), b.computeLuminance()]..sort();
          return (lights.last + 0.05) / (lights.first + 0.05);
        }

        expect(contrast(colors.onSurface, filled), greaterThan(4.5));
      });
    }
  }

  for (final variant in themeVariants) {
    for (final (name, card) in [('Slim', slim), ('Card + timer', timer)]) {
      testWidgets('$name lays out in ${variant.name}', (tester) async {
        await show(tester, card(), brightness: variant.brightness, textScale: variant.textScale);
        expect(tester.takeException(), isNull);
        expect(find.text('Undo'), findsOneWidget);
        final cardBox = tester.getRect(find.byType(card().runtimeType));
        final undoBox = tester.getRect(find.text('Undo'));
        expect(cardBox.contains(undoBox.center), isTrue);
      });
    }
  }

  for (final isReduced in [false, true]) {
    testWidgets('the card ${isReduced ? 'just shows' : 'rises and grows in'} on glass', (
      tester,
    ) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showFloatingMessage(
                ScaffoldMessenger.of(context),
                kind: FloatingMessageKind.undoCard,
                content: timer(),
                duration: const Duration(days: 1),
              ),
              child: const Text('show'),
            ),
          ),
          disableAnimations: isReduced,
        ),
      );
      await tester.tap(find.text('show'));
      await tester.pump();
      final glass = find.byWidgetPredicate(
        (widget) => widget is GlassPane && widget.kind == GlassKind.timedUndo,
      );
      final start = tester.getRect(glass);
      await tester.pump(const Duration(seconds: 1));
      final shown = tester.getRect(glass);
      final scale = start.width / shown.width;
      expect(scale, moreOrLessEquals(isReduced ? 1 : 0.96, epsilon: 0.005));
      expect(start.center.dy - shown.center.dy, moreOrLessEquals(isReduced ? 0 : 16, epsilon: 0.5));
    });
  }

  testWidgets('the covers show: nothing opaque is drawn over them (R1-B17)', (tester) async {
    await show(tester, timer());
    final overCovers = find.ancestor(
      of: find.byType(SongCover),
      matching: find.byWidgetPredicate(
        (widget) => widget is DecoratedBox && widget.position == DecorationPosition.foreground,
      ),
    );
    expect(overCovers, findsWidgets, reason: 'the 30% wash is drawn over each cover');
    for (final box in tester.widgetList<DecoratedBox>(overCovers)) {
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.boxShadow, isNull, reason: 'a shadow in front would paint over the cover');
      expect(decoration.color!.a, lessThan(0.5));
    }
  });

  // A picture of both cards 60% filled on their glass, to look at the wash, its straight front
  // edge and the clipped corners. Regenerate with --update-goldens and look at it first.
  for (final brightness in Brightness.values) {
    testWidgets('both cards 60% filled · ${brightness.name}', (tester) async {
      usePhoneWindow(tester, size: const Size(412, 260));
      await tester.pumpWidget(
        themedApp(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final card in [slim(), timer()])
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: GlassPane(kind: GlassKind.timedUndo, child: card),
                ),
            ],
          ),
          brightness: brightness,
        ),
      );
      await tester.pump(AppMotion.deleteUndoCard * 0.6);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/undo_cards_filling_${brightness.name}.png'),
      );
    });
  }
}
