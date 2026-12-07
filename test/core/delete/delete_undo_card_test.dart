import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/delete/delete_undo_card.dart';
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

  Finder ring() => find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.foregroundPainter is UndoRingPainter,
  );

  testWidgets('Slim: "Deleted", the quoted title and an Undo labelled for TalkBack', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await show(tester, slim());

    expect(find.textContaining('Deleted “Paper Lanterns”', findRichText: true), findsOneWidget);
    expect(find.bySemanticsLabel('Undo: put back Paper Lanterns'), findsOneWidget);
    expect(ring(), findsNothing);

    await tester.tap(find.text('Undo'));
    expect(undoTaps, 1);
    semantics.dispose();
  });

  testWidgets('Card + timer: "Deleted", "3 songs", the ring hint, and the ring runs out', (
    tester,
  ) async {
    await show(tester, timer());

    expect(find.text('Deleted'), findsOneWidget);
    expect(find.text('3 songs'), findsOneWidget);
    expect(find.text('Until the ring runs out'), findsOneWidget);
    expect(find.bySemanticsLabel('Undo: put back 3 songs'), findsOneWidget);
    expect(ring(), findsOneWidget);
    final context = tester.element(ring());
    final primary = Theme.of(context).colorScheme.primary;
    // The primary stroke (the button's fill is primary too, but not a 3 dp stroke).
    PaintPattern ringStroke() => paints
      ..something((method, arguments) {
        if (method != #drawPath) return false;
        final paint = arguments[1] as Paint;
        return paint.style == PaintingStyle.stroke &&
            paint.strokeWidth == UndoRingPainter.strokeWidth &&
            paint.color.toARGB32() == primary.toARGB32();
      });
    expect(tester.renderObject(ring()), ringStroke(), reason: 'the stroke that runs out');

    await tester.pump(AppMotion.deleteUndoCard);
    expect(tester.renderObject(ring()), isNot(ringStroke()), reason: 'only the track is left');
    expect(timeouts, 1);
  });

  testWidgets('the time waits while a finger is on the card, and runs on after', (tester) async {
    await show(tester, timer());

    final finger = await tester.startGesture(tester.getCenter(find.text('3 songs')));
    await tester.pump(AppMotion.deleteUndoCard * 2);
    expect(timeouts, 0, reason: 'held');

    await finger.up();
    await tester.pump();
    await tester.pump(AppMotion.deleteUndoCard);
    expect(timeouts, 1);
  });

  test('the ring: smooth, or in whole-second steps under reduced motion', () {
    const eight = Duration(seconds: 8);
    double left(double used, {required bool isStepped}) =>
        UndoRingPainter.remainingFraction(used, duration: eight, isStepped: isStepped);

    expect(left(0, isStepped: false), 1);
    expect(left(0.3, isStepped: false), closeTo(0.7, 1e-9));
    expect(left(1, isStepped: false), 0);
    // 2.4 s of 8 s used: two whole seconds have gone.
    expect(left(0.3, isStepped: true), closeTo(0.75, 1e-9));
    expect(left(0.1, isStepped: true), 1, reason: 'the first second is not over');
    expect(left(1, isStepped: true), 0);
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
