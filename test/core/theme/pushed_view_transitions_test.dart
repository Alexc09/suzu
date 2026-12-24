import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_motion.dart';

import '../ui_test_kit.dart';

/// A page pushed over another one: what it looks like at each moment, and that it leaves nothing
/// behind once it is closed.
void main() {
  final navigator = GlobalKey<NavigatorState>();

  Route<void> page(String name) =>
      MaterialPageRoute<void>(builder: (_) => Scaffold(body: Text(name)));

  Future<void> showFirstPage(
    WidgetTester tester, {
    bool disableAnimations = false,
    TextDirection? textDirection,
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      themedApp(
        Navigator(key: navigator, onGenerateRoute: (_) => page('first')),
        disableAnimations: disableAnimations,
        textDirection: textDirection,
      ),
    );
    await tester.pumpAndSettle();
  }

  Animation<double> animationOf(WidgetTester tester, String name) =>
      ModalRoute.of(tester.element(find.text(name, skipOffstage: false)))!.animation!;

  /// How far [name]'s page is from its place, in dp.
  double slideOf(WidgetTester tester, String name) =>
      tester.getTopLeft(find.text(name, skipOffstage: false)).dx;

  /// How visible [name]'s page is: all fades between it and its navigator together.
  double opacityOf(WidgetTester tester, String name) => tester
      .widgetList<FadeTransition>(
        find.ancestor(
          of: find.text(name, skipOffstage: false),
          matching: find.descendant(
            of: find.byKey(navigator),
            matching: find.byType(FadeTransition, skipOffstage: false),
            skipOffstage: false,
          ),
        ),
      )
      .fold(1, (all, fade) => all * fade.opacity.value);

  double fadeIn(double t) => const Interval(0.2, 0.9, curve: Curves.easeOut).transform(t);
  double fadeUnderneath(double t) => 1 - const Interval(0, 0.3).transform(t);
  double opening(double t) => AppMotion.pushSlide * (1 - AppMotion.standard.curve.transform(t));
  double closing(double t) => AppMotion.pushSlide * (1 - Curves.easeIn.transform(t));

  const frame = Duration(milliseconds: 16);

  /// Checks every frame until the slide ends; gives the number of frames in between.
  Future<int> expectEachFrame(
    WidgetTester tester,
    Animation<double> animation,
    double Function(double t) slide,
  ) async {
    var frames = 0;
    await tester.pump();
    while (animation.isAnimating) {
      final t = animation.value;
      expect(slideOf(tester, 'second'), closeTo(slide(t), 0.01), reason: 'place at $t');
      expect(opacityOf(tester, 'second'), closeTo(fadeIn(t), 0.001), reason: 'fade at $t');
      expect(opacityOf(tester, 'first'), closeTo(fadeUnderneath(t), 0.001), reason: 'under at $t');
      frames++;
      await tester.pump(frame);
    }
    return frames;
  }

  for (final (name, direction, side) in [
    ('left-to-right', TextDirection.ltr, 1.0),
    ('right-to-left', TextDirection.rtl, -1.0),
  ]) {
    testWidgets('a page slides and fades in, and out again, $name', (tester) async {
      await showFirstPage(tester, textDirection: direction);
      final restingPlace = slideOf(tester, 'first');
      navigator.currentState!.push(page('second'));
      await tester.pump();
      final animation = animationOf(tester, 'second');
      double from(double Function(double) slide, double t) => restingPlace + side * slide(t);
      expect(await expectEachFrame(tester, animation, (t) => from(opening, t)), greaterThan(5));
      expect(slideOf(tester, 'second'), restingPlace);
      navigator.currentState!.pop();
      expect(await expectEachFrame(tester, animation, (t) => from(closing, t)), greaterThan(5));
      expect(opacityOf(tester, 'first'), 1);
    });
  }

  testWidgets('with animations removed a page only fades', (tester) async {
    await showFirstPage(tester, disableAnimations: true);
    navigator.currentState!.push(page('second'));
    await tester.pump();
    final animation = animationOf(tester, 'second');
    await expectEachFrame(tester, animation, (_) => 0);
    navigator.currentState!.pop();
    await expectEachFrame(tester, animation, (_) => 0);
  });

  testWidgets('a page closed while it opens goes back from where it is, without a jump', (
    tester,
  ) async {
    await showFirstPage(tester);
    navigator.currentState!.push(page('second'));
    await tester.pump();
    final animation = animationOf(tester, 'second');
    while (animation.value < 0.4) {
      await tester.pump(frame);
    }
    navigator.currentState!.pop();
    await expectEachFrame(tester, animation, opening);
    expect(find.text('second'), findsNothing);
    expect(opacityOf(tester, 'first'), 1);
  });

  testWidgets('no animation of a page is left after it closed', (tester) async {
    final alive = Set<Object>.identity();
    void count(ObjectEvent event) {
      if (event.object is! CurvedAnimation) return;
      if (event is ObjectCreated) alive.add(event.object);
      if (event is ObjectDisposed) alive.remove(event.object);
    }

    FlutterMemoryAllocations.instance.addListener(count);
    addTearDown(() => FlutterMemoryAllocations.instance.removeListener(count));
    await showFirstPage(tester);
    final before = alive.length;
    expect(before, greaterThan(0), reason: 'the first page has its own');
    for (var i = 0; i < 10; i++) {
      navigator.currentState!.push(page('second'));
      await tester.pumpAndSettle(frame);
      navigator.currentState!.pop();
      await tester.pumpAndSettle(frame);
    }
    expect(alive.length, before);
    await tester.pumpWidget(const SizedBox());
    expect(alive, isEmpty);
  });
}
