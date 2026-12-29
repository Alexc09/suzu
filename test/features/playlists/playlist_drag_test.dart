import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/song_row.dart';

import '../../core/ui_test_kit.dart';
import '../../core/widgets/scrollbar_kit.dart';
import 'playlist_order_kit.dart';
import 'playlist_test_kit.dart';

/// Songs dragged in place on a playlist's page (design tonal-plmenu.js).
void main() {
  testWidgets('holding lifts the song where it is; nothing else moves or is built anew', (
    tester,
  ) async {
    final page = await OrderPage.open(tester);
    final tops = [for (var i = 0; i < 5; i++) page.top(i)];
    final rows = tester.elementList(find.byType(SongRow)).toList();
    final finger = await page.hold(2);
    expect(page.isOn, isTrue);
    expect([for (var i = 0; i < 5; i++) page.top(i)], tops);
    expect(tester.elementList(find.byType(SongRow)).toList(), rows);
    await page.drop(finger);
    expect(page.isOn, isTrue, reason: 'a drop does not end the mode');
    expect([for (var i = 0; i < 5; i++) page.top(i)], tops);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(page.isOn, isFalse);
    expect(find.text('New order saved'), findsNothing, reason: 'nothing was moved');
    expect([for (var i = 0; i < 5; i++) page.top(i)], tops);
    expect(tester.elementList(find.byType(SongRow)).toList(), rows);
    await page.close();
  });

  testWidgets('a finger that moves more than 8 does not lift', (tester) async {
    final page = await OrderPage.open(tester);
    final finger = await tester.startGesture(tester.getCenter(page.title(2)));
    await finger.moveBy(const Offset(9, 0));
    await tester.pump(const Duration(milliseconds: 600));
    expect(page.isOn, isFalse);
    await page.drop(finger);
    await page.close();
  });

  testWidgets('down and up past rows of two heights: the gap is as high as the dragged row', (
    tester,
  ) async {
    final page = await OrderPage.open(tester);
    double heightOf(int index) =>
        tester.getSize(find.ancestor(of: page.title(index), matching: find.byType(SongRow))).height;
    expect(heightOf(1), greaterThan(heightOf(0)));
    final tops = [for (var i = 0; i < 5; i++) page.top(i)];

    // Number 1 (two lines) below number 2 (one line).
    var finger = await page.hold(1);
    await page.drag(finger, heightOf(2) * 0.6);
    expect(page.top(1), closeTo(tops[1] + heightOf(2) * 0.6, 0.5), reason: 'under the finger');
    await tester.pump(const Duration(milliseconds: 100));
    expect(page.top(2), inExclusiveRange(tops[1], tops[2]), reason: 'it slides');
    await tester.pump(const Duration(milliseconds: 220));
    expect(page.top(2), closeTo(tops[2] - heightOf(1), 0.5));
    expect(page.top(3), tops[3]);
    await page.drop(finger);
    expect(page.top(1), closeTo(tops[1] + heightOf(2), 0.5));

    // And number 4 to the top, by its handle: at once, without a hold.
    finger = await tester.startGesture(tester.getCenter(page.handles.at(4)));
    await tester.pump(const Duration(milliseconds: 16));
    await page.drag(finger, -600);
    await page.drop(finger);
    expect(page.top(4) + page.position.pixels, closeTo(tops[0], 0.5));
    expect(await page.saved(), [0, 1, 2, 3, 4], reason: 'saved when the mode ends');
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(await page.saved(), [4, 0, 2, 1, 3]);
    await page.close();
  });

  testWidgets('near a bar the page scrolls, down past the screen and up again', (tester) async {
    final page = await OrderPage.open(tester, songCount: 60);
    await page.scrollTo(360);
    final finger = await page.hold(2);
    final y = tester.getCenter(page.title(2)).dy;
    final bottom = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    await page.drag(finger, bottom - 4 - y);
    final start = page.position.pixels;
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final scrolled = page.position.pixels - start;
    expect(
      scrolled,
      inInclusiveRange(0.96 * 900, 0.96 * 1080 + 1),
      reason: 'at most 1080 a second',
    );
    final lifted = find.text(titleOf(2), skipOffstage: false);
    expect(tester.getCenter(lifted).dy, closeTo(bottom - 4, 0.5), reason: 'under the finger');
    expect(tester.takeException(), isNull);

    await page.drag(finger, 70 - (bottom - 4));
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(page.position.pixels, greaterThan(150), reason: 'it stops at the first song');
    await page.drop(finger);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(await page.saved(), [2, 0, 1, ...List.generate(57, (i) => i + 3)]);
    await page.close();
  });

  testWidgets('a song that is in twice: only the one that is dragged moves', (tester) async {
    final page = await OrderPage.open(tester, songCount: 3, inPlaylist: [0, 2, 0, 1]);
    final finger = await tester.startGesture(tester.getCenter(page.title(0).last));
    await tester.pump(const Duration(milliseconds: 460));
    await page.drag(finger, 100);
    await page.drop(finger);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(await page.saved(), [0, 2, 1, 0]);
    await page.close();
  });

  testWidgets('the phone takes the touch away: the song goes back', (tester) async {
    final page = await OrderPage.open(tester);
    final tops = [page.top(0), page.top(1)];
    final finger = await page.hold(0);
    await page.drag(finger, 150);
    await finger.cancel();
    await settle(tester);
    expect([page.top(0), page.top(1)], tops);
    await page.close();
  });

  testWidgets('"Remove animations": rows are in their new place at once', (tester) async {
    final page = await OrderPage.open(tester, isMotionReduced: true);
    final tops = [page.top(0), page.top(2)];
    final finger = await page.hold(2);
    await finger.moveBy(const Offset(0, -400));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    expect(page.top(0), greaterThan(tops[0] + 50));
    await finger.up();
    await tester.pump(const Duration(milliseconds: 16));
    expect(page.top(2), closeTo(tops[0], 0.5));
    await settle(tester);
    await page.close();
  });

  testWidgets('keys on a focused handle, and what is read out', (tester) async {
    final page = await OrderPage.open(tester);
    final said = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<dynamic>(
      SystemChannels.accessibility,
      (message) async {
        final map = message as Map<dynamic, dynamic>;
        if (map['type'] == 'announce') said.add((map['data'] as Map)['message'] as String);
      },
    );
    await page.drop(await page.hold(0));
    expect(said, ['Drag mode. 5 songs in Road trip. Done is at the top right.']);
    Focus.of(tester.element(page.handles.first)).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await settle(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await settle(tester);
    expect(said.skip(1), [
      'Number 0, position 2 of 5',
      'Number 0, position 3 of 5',
      'Number 0, position 2 of 5',
    ]);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(await page.saved(), [1, 0, 2, 3, 4]);
    await page.close();
  });

  testWidgets('a screen reader has Move up and Move down on each row', (tester) async {
    final semantics = tester.ensureSemantics();
    final page = await OrderPage.open(tester, songCount: 3);
    List<String> actionsOf(int index) => [
      for (final id
          in tester.getSemantics(page.title(index)).getSemanticsData().customSemanticsActionIds ??
              const <int>[])
        // The hint of the hold has no label.
        ?CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(actionsOf(0), isEmpty);
    await page.drop(await page.hold(0));
    expect(actionsOf(0), ['Move down']);
    expect(actionsOf(1), unorderedEquals(['Move up', 'Move down']));
    expect(actionsOf(2), ['Move up']);
    expect(tester.getSemantics(page.title(1)).value, 'Position 2 of 3');
    tester.semantics.customAction(
      find.semantics.byLabel(RegExp('^Number 2')),
      const CustomSemanticsAction(label: 'Move up'),
    );
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(await page.saved(), [0, 2, 1]);
    semantics.dispose();
    await page.close();
  });

  for (final atEdge in [false, true]) {
    testWidgets(
      'under the thumb of the scrollbar, ${atEdge ? 'the edge takes the thumb' : 'a handle moves its song'}',
      (tester) async {
        final page = await OrderPage.open(tester, songCount: 60);
        await page.drop(await page.hold(1));
        expect(page.isOn, isTrue);
        await page.scrollTo(800);
        await tester.showThumb(find.byType(CustomScrollView));
        final index = List.generate(
          60,
          (i) => i,
        ).firstWhere((i) => page.row(i).evaluate().isNotEmpty && page.top(i) > 300);
        Offset handle() => tester.getCenter(
          find.descendant(of: page.row(index), matching: find.byIcon(AppIcons.dragIndicator)),
        );
        for (var i = 0; i < 3; i++) {
          await page.scrollTo(page.position.pixels + handle().dy - tester.thumb!.center.dy);
        }
        final before = page.position.pixels;
        final finger = await tester.startGesture(
          atEdge ? Offset(phoneSize.width - 6, handle().dy) : handle(),
        );
        await tester.pump(const Duration(milliseconds: 200));
        await page.drag(finger, 160);
        await page.drop(finger);
        final after = page.position.pixels;
        await tester.tap(find.text('Done'));
        await settle(tester);
        final order = List.generate(60, (i) => i);
        expect(await page.saved(), atEdge ? order : isNot(order));
        expect(after, atEdge ? greaterThan(before + 300) : closeTo(before, 300));
        await page.close();
      },
    );
  }
}
