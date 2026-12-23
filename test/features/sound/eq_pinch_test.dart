import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/sound/eq_curve_geometry.dart';
import 'package:music_player/features/sound/eq_curve_view.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';

void main() {
  testWidgets('a pinch that begins on the point next to it changes one point', (tester) async {
    usePhoneWindow(tester);
    const points = [
      EqPoint(frequencyHz: 1800, gainDb: 3, q: 1),
      EqPoint(frequencyHz: 4000, gainDb: 3, q: 1),
    ];
    var selected = 0;
    final pinched = <int>{};
    await tester.pumpWidget(
      themedApp(
        // The dot's bouncing shadow fails a check of debug builds on the way.
        disableAnimations: true,
        Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => EqCurveView(
              sound: const OutputSound(
                isEqOn: true,
                preset: OutputSound.customPreset,
                bassDb: 0,
                trebleDb: 0,
                points: points,
                isPreampAuto: true,
                preampDb: 0,
                autoEqId: null,
                autoEqFilters: [],
                isLevellingOn: false,
                targetLufs: -14,
                isSofteningOn: false,
              ),
              isAdvanced: true,
              selectedPoint: selected,
              gestures: EqCurveGestures(
                onTapEmpty: (_, _) {},
                onSelectPoint: (index) => setState(() => selected = index),
                onMovePoint: (_, _, _) {},
                onRemovePoint: (_) {},
                onPointQ: (index, _) => pinched.add(index),
                onPointGainStep: (_, _) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final graph = tester.getRect(find.byType(EqCurveView));
    final geometry = EqCurveGeometry(graph.size);
    Offset at(int index) =>
        graph.topLeft + geometry.pointAt(points[index].frequencyHz, points[index].gainDb);
    final first = await tester.startGesture(at(0));
    await tester.pump();
    expect(selected, 0);
    final second = await tester.startGesture(at(1) * 2 - at(0));
    await tester.pump();
    // Several moves come in before the next frame.
    for (var i = 0; i < 6; i++) {
      await first.moveBy(const Offset(0, -6));
      await second.moveBy(const Offset(0, 6));
    }
    await tester.pump();
    await first.up();
    await second.up();
    await tester.pumpAndSettle();
    expect(pinched, {1});
    expect(selected, 1);
  });
}
