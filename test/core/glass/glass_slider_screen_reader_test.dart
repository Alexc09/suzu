import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';

import '../iphone_reader_books.dart';
import '../ui_test_kit.dart';

/// The iPhone forgets every part of the screen reader's tree that can't be reached from the top.
/// If a later update names such a part without sending it again, Flutter 3.44.1 empties the whole
/// tree there until the app restarts (flutter/flutter#194541). [IPhoneTree] keeps the same books.
void main() {
  final binding = IPhoneReaderBinding();

  Future<void> fadeIn(WidgetTester tester, Widget slider) async {
    final semantics = tester.ensureSemantics();
    binding.tree.clear();
    Widget page(Widget child) => themedApp(
      Scaffold(
        body: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: child),
      ),
      brightness: Brightness.light,
      textScale: 1,
      disableAnimations: false,
    );
    await tester.pumpWidget(page(const Text('Before')));
    await tester.pumpWidget(page(slider));
    await tester.pumpAndSettle();
    await tester.pumpWidget(page(const Text('After')));
    await tester.pumpAndSettle();
    expect(binding.tree.updates, greaterThan(2), reason: 'the test must see the updates');
    expect(binding.tree.lostParts, isEmpty);
    semantics.dispose();
  }

  testWidgets('a slider that fades in names no part the iPhone has forgotten', (tester) async {
    await fadeIn(tester, GlassSlider(value: 0.5, onChanged: (_) {}));
  });

  testWidgets('the name stands directly over the slider', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      themedApp(
        Scaffold(
          body: GlassSlider(label: 'Bass', value: 0.5, onChanged: (_) {}),
        ),
        brightness: Brightness.light,
        textScale: 1,
        disableAnimations: false,
      ),
    );
    final slider = find.semantics.byFlag(ui.SemanticsFlag.isSlider).evaluate().single;
    expect(slider.value, '50%');
    expect(slider.parent!.label, 'Bass');
    semantics.dispose();
  });

  testWidgets('a range slider that fades in names no part the iPhone has forgotten', (
    tester,
  ) async {
    await fadeIn(tester, GlassRangeSlider(values: const RangeValues(0.2, 0.8), onChanged: (_) {}));
  });

  testWidgets(
    'the bar of a song\'s length is one part: name, value, moves, whole width',
    (tester) async {
      final semantics = tester.ensureSemantics();
      binding.tree.clear();
      var value = 50.0;
      final moves = <String>[];
      await tester.pumpWidget(
        themedApp(
          StatefulBuilder(
            builder: (context, setState) => GlassSlider.songLength(
              label: 'Position in song',
              value: value,
              max: 200,
              semanticFormatterCallback: (value) => '${value.round()} s',
              onChangeStart: (value) => moves.add('start ${value.round()}'),
              onChanged: (moved) => setState(() => value = moved),
              onChangeEnd: (value) => moves.add('end ${value.round()}'),
            ),
          ),
        ),
      );
      final bar = find.semantics.byLabel('Position in song');
      // A move is 10% on iPhone and 5% on Android, as with Flutter's own slider.
      final step = defaultTargetPlatform == TargetPlatform.iOS ? 20 : 10;
      final part = bar.evaluate().single;
      expect(
        part,
        isSemantics(
          value: '50 s',
          increasedValue: '${50 + step} s',
          decreasedValue: '${50 - step} s',
          isSlider: true,
          isEnabled: true,
          isFocusable: true,
          hasIncreaseAction: true,
          hasDecreaseAction: true,
        ),
      );
      expect(part.childrenCount, 0);
      expect(part.rect.size, tester.getSize(find.byType(Slider)));
      tester.semantics.increase(bar);
      await tester.pumpAndSettle();
      expect(value, 50 + step);
      expect(moves, ['start 50', 'end ${50 + step}']);
      expect(binding.tree.lostParts, isEmpty);
      semantics.dispose();
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}),
  );
}
