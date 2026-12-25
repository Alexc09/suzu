import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/music_map/home_card/small_town_picture.dart';
import 'package:music_player/features/music_map/layout/town_layout.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';

import '../../../core/ui_test_kit.dart';

void main() {
  Iterable<TownPlace> expectWholeTown(WidgetTester tester) {
    final paint = tester.widget<CustomPaint>(
      find.descendant(of: find.byType(SmallTownPicture), matching: find.byType(CustomPaint)),
    );
    final picture = Offset.zero & paint.size;
    final scene = (paint.foregroundPainter! as TownPainter).scene;
    expect(scene.neighbourhoods, hasLength(3));
    for (final neighbourhood in scene.neighbourhoods) {
      expect(neighbourhood.houses, isNotEmpty);
      for (final point in neighbourhood.place.outline()) {
        expect(picture.contains(point), isTrue, reason: '${neighbourhood.kind} at $point');
      }
    }
    return scene.neighbourhoods.map((neighbourhood) => neighbourhood.place);
  }

  testWidgets('no neighbourhood is cut off at an edge of the picture', (tester) async {
    await tester.pumpWidget(themedApp(const Center(child: SmallTownPicture())));
    expect(tester.getSize(find.byType(SmallTownPicture)), const Size(88, 64));
    expectWholeTown(tester);
  });

  // Home's card on a small phone, on a phone, and with the phone or a tablet on its side.
  for (final width in const [224.0, 264.0, 355.0, 760.0, 1200.0]) {
    testWidgets('$width wide: the town fills it, no neighbourhood is cut off', (tester) async {
      usePhoneWindow(tester, size: Size(width, 640));
      await tester.pumpWidget(themedApp(const Center(child: SmallTownPicture.wide())));
      expect(tester.getSize(find.byType(SmallTownPicture)), Size(width, 64));
      final paint = find.descendant(
        of: find.byType(SmallTownPicture),
        matching: find.byType(CustomPaint),
      );
      expect(tester.getRect(paint).width, moreOrLessEquals(width));
      final townWidth = tester.widget<CustomPaint>(paint).size.width;
      final across = [for (final place in expectWholeTown(tester)) place.centre.dx / townWidth];
      expect(across.reduce(math.min), lessThan(0.3));
      expect(across.reduce(math.max), greaterThan(0.7));
    });
  }
}
