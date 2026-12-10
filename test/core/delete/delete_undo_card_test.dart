import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/delete_undo_card.dart';
import 'package:music_player/core/delete/undo_countdown_look.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/widgets/floating_message.dart';
import 'package:music_player/core/widgets/song_cover.dart';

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
      ),
    );
    await tester.pump(AppMotion.bouncy.settleDuration);
  }

  Finder line() => find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.foregroundPainter is UndoLinePainter,
  );

  /// The primary line of 2 (the button's fill is primary too, but not a stroke).
  PaintPattern lineStroke(Color primary) => paints
    ..something((method, arguments) {
      if (method != #drawPath) return false;
      final paint = arguments[1] as Paint;
      return paint.style == PaintingStyle.stroke &&
          paint.strokeWidth == UndoLinePainter.strokeWidth &&
          paint.strokeCap == StrokeCap.round &&
          paint.color.toARGB32() == primary.toARGB32();
    });

  testWidgets('Slim: "Deleted", the quoted title, an Undo labelled for TalkBack, and the line', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(tester, slim());

    expect(find.textContaining('Deleted “Paper Lanterns”', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel('Undo: put back Paper Lanterns'), findsOneWidget);
    expect(line(), findsOneWidget);

    await tester.tap(find.text('Undo'));
    expect(undoTaps, 1);
    semantics.dispose();
  });

  testWidgets(
    'several songs: "Deleted", "3 songs", "In the trash for 30 days", no ring on the pill; the '
    'line draws round the card and the card goes after 5 s',
    (tester) async {
      await show(tester, timer());

      expect(AppMotion.deleteUndoCard, const Duration(seconds: 5));
      expect(find.text('Deleted'), findsOneWidget);
      expect(find.text('3 songs'), findsOneWidget);
      expect(find.text('In the trash for 30 days'), findsOneWidget);
      expect(find.bySemanticsLabel('Undo: put back 3 songs'), findsOneWidget);
      expect(line(), findsOneWidget, reason: 'one countdown, round the card');
      final primary = Theme.of(tester.element(line())).colorScheme.primary;
      // The line wraps the whole card, not the pill.
      expect(tester.getSize(line()).width, greaterThan(tester.getSize(find.text('Undo')).width * 4));
      await tester.pump(AppMotion.deleteUndoCard * 0.5);
      expect(tester.renderObject(line()), lineStroke(primary), reason: 'half drawn');

      await tester.pump(AppMotion.deleteUndoCard * 0.5);
      expect(timeouts, 1);
    },
  );

  testWidgets('the time waits while a finger is on the card, and runs on with at least 1.2 s', (
    tester,
  ) async {
    await show(tester, timer());
    await tester.pump(const Duration(milliseconds: 4500));

    final finger = await tester.startGesture(tester.getCenter(find.text('3 songs')));
    await tester.pump(AppMotion.deleteUndoCard * 2);
    expect(timeouts, 0, reason: 'held');

    await finger.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1100));
    expect(timeouts, 0, reason: 'only 0.5 s was left, it gets 1.2 s');
    await tester.pump(const Duration(milliseconds: 200));
    expect(timeouts, 1);
  });

  test('the line: drawn from the top left where the corner ends, smooth, or in 5 steps', () {
    double drawn(double used, {required bool isStepped}) =>
        UndoLinePainter.drawnFraction(used, seconds: 5, isStepped: isStepped);

    expect(drawn(0, isStepped: false), 0);
    expect(drawn(0.3, isStepped: false), closeTo(0.3, 1e-9));
    expect(drawn(1, isStepped: false), 1);
    // 1.5 s of 5 s: one whole second has gone.
    expect(drawn(0.3, isStepped: true), closeTo(0.2, 1e-9));
    expect(drawn(0.1, isStepped: true), 0, reason: 'the first second is not over');
    expect(drawn(1, isStepped: true), 1);

    final path = UndoLinePainter.lineOf(const Size(300, 80), 28);
    final metric = path.computeMetrics().first;
    // 1 inside the edge plus half the line: the line's middle is 2 in.
    expect(metric.getTangentForOffset(0)!.position, const Offset(28, 2));
    // Clockwise: along the top first.
    expect(metric.getTangentForOffset(10)!.position.dx, greaterThan(28));
    expect(metric.getTangentForOffset(10)!.position.dy, closeTo(2, 1e-6));
  });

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
        (widget) => widget is GlassPane && widget.kind == GlassKind.undoCard,
      );
      final start = tester.getRect(glass);
      await tester.pump(const Duration(seconds: 1));
      final shown = tester.getRect(glass);
      final scale = start.width / shown.width;
      expect(scale, moreOrLessEquals(isReduced ? 1 : 0.96, epsilon: 0.005));
      expect(
        start.center.dy - shown.center.dy,
        moreOrLessEquals(isReduced ? 0 : 16, epsilon: 0.5),
      );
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
}
