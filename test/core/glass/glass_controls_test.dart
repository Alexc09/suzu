import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/glass/glass_drop.dart' show RenderGlassDropField;

import '../ui_test_kit.dart';
import 'glass_test_kit.dart';

void main() {
  // One for the whole file: a page pumped twice must keep its engine.
  final engine = readyEngine();

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool disableAnimations = false,
  }) async {
    await startEngine(tester, engine);
    await tester.pumpWidget(
      themedApp(
        GlassHost(
          engine: engine,
          child: Scaffold(
            body: Center(child: SizedBox(width: 320, child: child)),
          ),
        ),
        brightness: brightness,
        textScale: textScale,
        disableAnimations: disableAnimations,
      ),
    );
  }

  testWidgets('the switch is 60 × 32 in a 48 high touch area and changes on a tap', (tester) async {
    var isOn = false;
    await pump(
      tester,
      Center(
        child: StatefulBuilder(
          builder: (_, setState) =>
              GlassSwitch(value: isOn, onChanged: (value) => setState(() => isOn = value)),
        ),
      ),
    );
    expect(tester.getSize(find.byType(GlassSwitch)), const Size(60, 48));
    await tester.tap(find.byType(GlassSwitch));
    await tester.pump();
    expect(isOn, isTrue);
    expect(SchedulerBinding.instance.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse, reason: 'it must come to rest');
    expect(
      tester.getSemantics(find.byType(InkWell)),
      isSemantics(hasToggledState: true, isToggled: true, hasTapAction: true),
    );
  });

  testWidgets('"Remove animations": the switch changes without moving', (tester) async {
    final isOn = ValueNotifier(false);
    addTearDown(isOn.dispose);
    await pump(
      tester,
      Center(
        child: ValueListenableBuilder(
          valueListenable: isOn,
          builder: (_, value, _) => GlassSwitch(value: value, onChanged: (_) {}),
        ),
      ),
      disableAnimations: true,
    );
    await tester.pumpAndSettle();
    isOn.value = true;
    // Setting the new place asks for one frame; an animation would ask for more.
    await tester.pump();
    await tester.pump();
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
  });

  testWidgets('the slider drags, swells while it is held and comes to rest', (tester) async {
    var value = 0.5;
    var ends = 0;
    await pump(
      tester,
      StatefulBuilder(
        builder: (_, setState) => GlassSlider(
          value: value,
          onChanged: (next) => setState(() => value = next),
          onChangeEnd: (_) => ends++,
        ),
      ),
    );
    final box = tester.getRect(find.byType(Slider));
    expect(box.height, 48);
    final gesture = await tester.startGesture(box.center);
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveBy(const Offset(33, 0));
    await tester.pumpAndSettle();
    // The drop's centre travels the width less 14 dp at each end.
    expect(value, closeTo(0.5 + 73 / (320 - 28), 0.02));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(ends, 1);
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the range slider moves the drop under the finger', (tester) async {
    var values = const RangeValues(0.2, 0.8);
    await pump(
      tester,
      StatefulBuilder(
        builder: (_, setState) =>
            GlassRangeSlider(values: values, onChanged: (next) => setState(() => values = next)),
      ),
    );
    final box = tester.getRect(find.byType(RangeSlider));
    expect(box.height, 48);
    final end = Offset(box.left + 14 + 0.8 * (box.width - 28), box.center.dy);
    await tester.dragFrom(end, const Offset(-60, 0));
    await tester.pumpAndSettle();
    expect(values.start, 0.2);
    expect(values.end, lessThan(0.7));
    expect(tester.takeException(), isNull);
  });

  group('choice button', () {
    Widget choice(String picked, [ValueChanged<String>? onPicked]) => GlassChoice<String>(
      options: const [('off', 'Off'), ('short', 'Short'), ('long', 'Long')],
      picked: picked,
      onPicked: onPicked ?? (_) {},
    );
    RenderGlassDropField field(WidgetTester tester) =>
        tester.renderObject(find.byWidgetPredicate((w) => w.runtimeType.toString() == '_DropArea'));

    testWidgets('the drop lies behind the picked word, 3 from the edge', (tester) async {
      await pump(tester, choice('off'));
      expect(tester.getSize(find.byType(GlassChoice<String>)).height, 48);
      final drop = field(tester).dropBox!;
      expect(drop.left, 3);
      expect(drop.width, closeTo(320 / 3 - 6, 0.01));
      expect(drop.height, 38);
    });

    testWidgets('it can be only as wide as its words', (tester) async {
      await pump(
        tester,
        Align(
          child: GlassChoice<String>(
            options: const [('a', 'A'), ('b', 'Longer')],
            picked: 'b',
            onPicked: (_) {},
            fillsWidth: false,
          ),
        ),
      );
      expect(tester.getSize(find.byType(GlassChoice<String>)).width, lessThan(200));
      expect(field(tester).dropBox!.width, greaterThan(tester.getSize(find.text('Longer')).width));
    });

    testWidgets('another pick sends the drop on its way from where it is', (tester) async {
      await pump(tester, choice('off'));
      final start = field(tester).dropBox!;
      await pump(tester, choice('long'));
      expect(field(tester).dropBox, start);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final onTheWay = field(tester).dropBox!;
      expect(onTheWay.width, greaterThan(start.width));
      await tester.pumpAndSettle();
      expect(field(tester).dropBox!.left, closeTo(320 * 2 / 3 + 3, 0.01));
    });

    testWidgets('"Remove animations": the drop is there at once', (tester) async {
      await pump(tester, choice('off'), disableAnimations: true);
      await pump(tester, choice('long'), disableAnimations: true);
      expect(field(tester).dropBox!.left, closeTo(320 * 2 / 3 + 3, 0.01));
    });

    testWidgets('picks on a tap and fits at 200% text, light and dark', (tester) async {
      for (final brightness in Brightness.values) {
        String? picked;
        await pump(
          tester,
          choice('off', (value) => picked = value),
          brightness: brightness,
          textScale: largeTextScale,
        );
        await tester.tap(find.text('Short'));
        expect(picked, 'short');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  });
}
