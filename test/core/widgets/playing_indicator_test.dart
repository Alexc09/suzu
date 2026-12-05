import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/playing_indicator.dart';

void main() {
  Widget indicator({bool isAnimating = true, bool disableAnimations = false}) =>
      MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Center(
          child: PlayingIndicator(color: Colors.blue, isAnimating: isAnimating),
        ),
      );

  testWidgets('moving bars do not ask for a frame on every screen refresh', (
    tester,
  ) async {
    await tester.pumpWidget(indicator());
    await tester.pump();
    // A Ticker-driven animation keeps a frame scheduled at all times.
    expect(tester.binding.hasScheduledFrame, isFalse);

    final before = await _barsImage(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(await _barsImage(tester), isNot(before)); // still moving
  });

  testWidgets('stand still when paused, under Remove animations, or covered', (
    tester,
  ) async {
    for (final widget in [
      indicator(isAnimating: false),
      indicator(disableAnimations: true),
      TickerMode(enabled: false, child: indicator()),
    ]) {
      await tester.pumpWidget(widget);
      final before = await _barsImage(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(await _barsImage(tester), before);
      await tester.pumpWidget(const SizedBox());
    }
  });
}

/// The painted bars as bytes, to compare two moments.
Future<List<int>> _barsImage(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.descendant(
      of: find.byType(PlayingIndicator),
      matching: find.byType(RepaintBoundary),
    ),
  );
  final image = await tester.runAsync(() => boundary.toImage());
  final bytes = await tester.runAsync(() => image!.toByteData());
  return bytes!.buffer.asUint8List().toList();
}
