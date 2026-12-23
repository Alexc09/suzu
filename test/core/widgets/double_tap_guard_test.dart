import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/double_tap_guard.dart';

import '../double_tap.dart';

void main() {
  late List<String> rows;

  Future<void> show(WidgetTester tester) async {
    rows = ['a', 'b', 'c', 'd'];
    await tester.pumpWidget(
      MaterialApp(
        builder: (_, child) => DoubleTapGuard(child: child!),
        home: StatefulBuilder(
          builder: (context, setState) => Column(
            children: [
              for (final row in rows)
                TextButton(
                  onPressed: () {
                    DoubleTapGuard.ignoreSecondTap(context);
                    setState(() => rows.remove(row));
                  },
                  child: Text(row),
                ),
              TextButton(onPressed: () => rows.add('plain'), child: const Text('plain')),
            ],
          ),
        ),
      ),
    );
  }

  const first = Duration(seconds: 1);

  testWidgets('the second tap within the double tap time does nothing, later ones work at once', (
    tester,
  ) async {
    await show(tester);
    final place = tester.getCenter(find.text('a'));
    for (final (time, left) in [
      (first, 3),
      (first + const Duration(milliseconds: 80), 3),
      (first + kDoubleTapTimeout - const Duration(milliseconds: 1), 3),
      (first + kDoubleTapTimeout, 2),
    ]) {
      await tapAtTime(tester, place, time);
      await tester.pump();
      expect(rows, hasLength(left), reason: '$time');
    }
  });

  testWidgets('touches without a time, and buttons that do not ask, are left alone', (
    tester,
  ) async {
    await show(tester);
    final place = tester.getCenter(find.text('a'));
    await tester.tapAt(place);
    await tester.pump();
    await tester.tapAt(place);
    await tester.pump();
    expect(rows, ['c', 'd']);

    await doubleTap(tester, find.text('plain'));
    expect(rows, ['c', 'd', 'plain', 'plain']);
  });

  testWidgets('a screen reader sees nothing of it and is never held up', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester);
    await tapAtTime(tester, tester.getCenter(find.text('a')), first);
    await tester.pump();
    tester.semantics.tap(find.semantics.byLabel('b'));
    await tester.pump();
    tester.semantics.tap(find.semantics.byLabel('c'));
    await tester.pump();
    expect(rows, ['d']);
    semantics.dispose();
  });
}
