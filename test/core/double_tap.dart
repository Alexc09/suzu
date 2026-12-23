import 'package:flutter_test/flutter_test.dart';

/// Taps twice at the middle of [target] as a finger does: the second time [gap] later, and wherever
/// the first tap has moved things by then. The touches carry their times, as on a phone.
Future<void> doubleTap(
  WidgetTester tester,
  Finder target, {
  Duration gap = const Duration(milliseconds: 160),
}) => doubleTapAt(tester, tester.getCenter(target), gap: gap);

/// [doubleTap] at [place].
Future<void> doubleTapAt(
  WidgetTester tester,
  Offset place, {
  Duration gap = const Duration(milliseconds: 160),
}) async {
  const firstTap = Duration(seconds: 1);
  await tapAtTime(tester, place, firstTap);
  // Frames and saved data come in between.
  const steps = 4;
  for (var i = 0; i < steps; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(gap ~/ steps);
  }
  await tapAtTime(tester, place, firstTap + gap);
  await tester.pump();
}

/// A short tap that ends at [time] of the touch events' clock.
Future<void> tapAtTime(WidgetTester tester, Offset place, Duration time) async {
  final finger = await tester.createGesture();
  await finger.down(place, timeStamp: time);
  await finger.up(timeStamp: time);
}
