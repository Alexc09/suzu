import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/shuffle_split_button.dart';
import 'package:music_player/core/widgets/soft_buttons.dart';

import '../ui_test_kit.dart';

void main() {
  Future<void> show(WidgetTester tester, double width, {int count = 0, double textScale = 1}) async {
    usePhoneWindow(tester, size: Size(width, 800), pixelRatio: 1);
    await tester.pumpWidget(
      themedApp(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 800), textScaler: TextScaler.linear(textScale)),
          child: Scaffold(
            body: SoftButtonBar(
              sort: SoftSortButton(name: 'Release year', order: 'Newest first', onPressed: () {}),
              filter: SoftFilterButton(count: count, onPressed: () {}),
              shuffle: ShuffleSplitButton(isInBar: true, onShuffle: () {}, onOptions: () {}),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('Filter is an icon below 386, a word from 386, and a number when on', (tester) async {
    await show(tester, 385);
    expect(find.text('Filter'), findsNothing);
    expect(find.bySemanticsLabel('Filter'), findsOneWidget);
    await show(tester, 386);
    expect(find.text('Filter'), findsOneWidget);
    await show(tester, 386, count: 2);
    expect(find.text('Filter'), findsNothing);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('a long sort name is two lines without its dot when there is no room', (
    tester,
  ) async {
    await show(tester, 900);
    expect(find.text('Release year · Newest first', findRichText: true), findsOneWidget);
    await show(tester, 320);
    expect(find.text('Release year'), findsOneWidget);
    expect(find.text('Newest first'), findsOneWidget);
    expect(tester.getSize(find.byType(SoftSortButton)).height, 48);
    await show(tester, 320, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Shuffle ends at the side margin, 6 after Filter, with 48 wide touch areas', (
    tester,
  ) async {
    await show(tester, 360);
    final parts = find.descendant(
      of: find.byType(ShuffleSplitButton),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(parts.first), const Size(42, 48));
    expect(tester.getSize(parts.last), const Size(34, 48));
    expect(tester.getRect(parts.last).right, 360 - 16);
    expect(
      tester.getRect(parts.first).left - tester.getRect(find.byType(SoftFilterButton)).right,
      6,
    );
    expect(tester.getSize(find.byType(ShuffleSplitButton)), const Size(96, 48));
  });
}
