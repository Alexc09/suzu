import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/music_map/home_card/small_town_picture.dart';
import 'package:music_player/features/music_map/town/town_painter.dart';
import 'package:flutter/widgets.dart';

import '../../../core/ui_test_kit.dart';

void main() {
  testWidgets('no neighbourhood is cut off at an edge of the picture', (tester) async {
    await tester.pumpWidget(themedApp(const Center(child: SmallTownPicture())));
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
  });
}
