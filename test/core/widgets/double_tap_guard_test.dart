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

  testWidgets('the second tap that opens or closes a page does nothing on the page there now', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [DoubleTapRouteObserver()],
        builder: (_, child) => DoubleTapGuard(child: child!),
        home: Builder(
          builder: (context) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              pressed++;
              Navigator.of(context).push(
                PageRouteBuilder<void>(
                  transitionDuration: Duration.zero,
                  reverseTransitionDuration: Duration.zero,
                  pageBuilder: (context, _, _) => GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      pressed++;
                      Navigator.of(context).pop();
                    },
                    child: const Text('opened page'),
                  ),
                ),
              );
            },
            child: const Text('first page'),
          ),
        ),
      ),
    );
    const place = Offset(100, 100);
    await doubleTapAt(tester, place);
    await tester.pumpAndSettle();
    expect((pressed, find.text('opened page').evaluate().length), (1, 1));

    // As on the phone, the next double tap comes later on the touches' clock.
    for (final time in [const Duration(seconds: 2), const Duration(milliseconds: 2160)]) {
      await tapAtTime(tester, place, time);
      await tester.pump(const Duration(milliseconds: 160));
    }
    await tester.pumpAndSettle();
    expect((pressed, find.text('opened page').evaluate().length), (2, 0));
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
