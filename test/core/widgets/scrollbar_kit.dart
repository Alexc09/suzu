import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/list_scrollbar.dart';

/// Works the thumb of the [ListScrollbar] on a page or in a sheet.
extension ScrollbarTester on WidgetTester {
  static final Finder _strip = find.descendant(
    of: find.byType(ListScrollbar),
    matching: find.byWidgetPredicate((w) => w is CustomPaint && '${w.painter}'.contains('Thumb')),
  );

  /// Where the thumb of the topmost scrollbar is seen; null while none shows.
  Rect? get thumb {
    if (_strip.evaluate().isEmpty) return null;
    final strip = _strip.last;
    final canvas = TestRecordingCanvas();
    widget<CustomPaint>(strip).painter!.paint(canvas, getSize(strip));
    final drawn = canvas.invocations.map((call) => call.invocation);
    for (final call in drawn) {
      if (call.memberName != #drawRRect) continue;
      return (call.positionalArguments.first as RRect).outerRect.shift(getTopLeft(strip));
    }
    return null;
  }

  /// Scrolls [list] a little, so that the thumb shows.
  Future<void> showThumb(Finder list) async {
    await drag(list, const Offset(-1, -60), warnIfMissed: false);
    await pump();
    await pump(const Duration(milliseconds: 300));
  }

  /// Puts a finger on the thumb, which must show, and waits until it has hold of it.
  Future<TestGesture> takeThumb() async {
    final finger = await startGesture(thumb!.center);
    await pump(const Duration(milliseconds: 200));
    return finger;
  }

  /// Moves [finger] by [distance] down, in [steps] frames.
  Future<void> moveThumb(TestGesture finger, double distance, {int steps = 20}) async {
    for (var i = 0; i < steps; i++) {
      await finger.moveBy(Offset(0, distance / steps));
      await pump(const Duration(milliseconds: 16));
    }
  }
}
