import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/selection/song_selection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/features/playlists/playlist_page.dart';

import 'playlist_order_kit.dart';
import 'playlist_test_kit.dart';

/// When the new order of a playlist is saved, and what Undo does.
void main() {
  BuildContext pageContext(WidgetTester tester) =>
      tester.element(find.byType(PlaylistPage, skipOffstage: false));

  final waysOut = <String, Future<void> Function(WidgetTester tester)>{
    'Done': (tester) => tester.tap(find.text('Done')),
    'the back arrow': (tester) => tester.tap(find.byTooltip('Back')),
    'Back': (tester) => tester.binding.handlePopRoute(),
    'Play': (tester) => tester.tap(find.bySemanticsLabel('Play')),
    'Shuffle': (tester) => tester.tap(find.bySemanticsLabel('Shuffle')),
    'Sort': (tester) => tester.tap(find.text('My order')),
    'Filter': (tester) => tester.tap(find.bySemanticsLabel('Filter')),
    'the page closes': (tester) async =>
        Navigator.of(pageContext(tester)).popUntil((route) => route.isFirst),
    'another page covers it': (tester) async {
      unawaited(
        Navigator.of(
          pageContext(tester),
        ).push(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
      );
    },
  };
  for (final MapEntry(key: name, value: leave) in waysOut.entries) {
    testWidgets('saves and offers Undo: $name', (tester) async {
      final page = await OrderPage.open(tester);
      await page.moveFirstDown();
      expect(await page.saved(), [0, 1, 2, 3, 4]);
      await leave(tester);
      await settle(tester);
      expect(await page.saved(), [1, 0, 2, 3, 4]);
      expect(find.text('New order saved'), findsOneWidget);
      expect(page.isOn && name != 'Sort', isFalse);
      if (name == 'Play' || name == 'Shuffle') {
        expect(page.played.single, [
          for (final i in [1, 0, 2, 3, 4]) page.songs[i],
        ]);
      }
      if (name.toLowerCase().contains('back')) {
        expect(find.byType(PlaylistPage), findsOneWidget, reason: 'Back ends only the mode');
      }
      await page.close();
    });
  }

  testWidgets('another tab is chosen', (tester) async {
    final page = await OrderPage.open(tester);
    await page.moveFirstDown();
    page.isTabShown.value = false;
    await settle(tester);
    expect(await page.saved(), [1, 0, 2, 3, 4]);
    expect(find.text('New order saved'), findsOneWidget);
    await page.close();
  });

  group('the app goes to the background', () {
    Future<void> background(WidgetTester tester) async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }

    Future<void> comeBack(WidgetTester tester) async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
    }

    testWidgets('each time it saves, the mode stays on, and one Undo takes all back', (
      tester,
    ) async {
      final page = await OrderPage.open(tester);
      await page.moveFirstDown();
      await background(tester);
      expect(await page.saved(), [1, 0, 2, 3, 4]);
      await comeBack(tester);
      expect(page.isOn, isTrue);
      expect(find.text('New order saved'), findsNothing);

      final finger = await page.hold(2);
      await page.drag(finger, 70);
      await page.drop(finger);
      await background(tester);
      final second = await page.saved();
      expect(second, isNot([1, 0, 2, 3, 4]));
      await comeBack(tester);
      expect(find.text('New order saved'), findsNothing);

      await tester.tap(find.text('Done'));
      await settle(tester);
      expect(page.isOn, isFalse);
      expect(await page.saved(), second);
      expect(find.text('New order saved'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await settle(tester);
      expect(await page.saved(), [0, 1, 2, 3, 4]);
      expect(page.top(0), lessThan(page.top(1)));
      await page.close();
    });

    testWidgets('songs moved back to where they were: nothing to tell', (tester) async {
      final page = await OrderPage.open(tester);
      await page.moveFirstDown();
      await background(tester);
      await comeBack(tester);
      final finger = await page.hold(1);
      await page.drag(finger, 70);
      await page.drop(finger);
      await tester.tap(find.text('Done'));
      await settle(tester);
      expect(await page.saved(), [0, 1, 2, 3, 4]);
      expect(find.text('New order saved'), findsNothing);
      await page.close();
    });
  });

  testWidgets('Undo puts the old order back on the page and keeps songs added since', (
    tester,
  ) async {
    final page = await OrderPage.open(tester, songCount: 6, inPlaylist: [0, 1, 2, 3]);
    final top = page.top(0);
    await page.moveFirstDown();
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(page.top(1), closeTo(top, 0.5));
    await tester.runAsync(() => page.repository.addSongs(page.playlist, [page.songs[5]]));
    await settle(tester);
    await tester.tap(find.text('Undo'));
    await settle(tester);
    expect(page.top(0), closeTo(top, 0.5));
    expect(await page.saved(), [0, 1, 2, 3, 5]);
    await page.close();
  });

  testWidgets('a song added and one removed while a song is dragged', (tester) async {
    final page = await OrderPage.open(tester, songCount: 6, inPlaylist: [0, 1, 2, 3]);
    final finger = await page.hold(0);
    await page.drag(finger, 70);
    await tester.runAsync(() async {
      final entries = await page.repository.entries(page.playlist);
      await page.repository.removeEntry(page.playlist, entries[2].id);
    });
    // The page's own query has to end before the next write.
    await settle(tester);
    await tester.runAsync(() => page.repository.addSongs(page.playlist, [page.songs[5]]));
    await settle(tester);
    expect(page.title(2), findsNothing);
    expect(page.title(5), findsOneWidget);
    await page.drop(finger);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(await page.saved(), [1, 0, 3, 5]);
    await page.close();
  });

  testWidgets('the dragged song itself is removed', (tester) async {
    final page = await OrderPage.open(tester);
    final finger = await page.hold(0);
    await page.drag(finger, 70);
    await tester.runAsync(() async {
      final entries = await page.repository.entries(page.playlist);
      await page.repository.removeEntry(page.playlist, entries[0].id);
    });
    await settle(tester);
    await page.drag(finger, 70);
    await page.drop(finger);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(await page.saved(), [1, 2, 3, 4]);
    await page.close();
  });

  testWidgets('an order that can not be saved is told', (tester) async {
    final page = await OrderPage.open(tester);
    await page.moveFirstDown();
    await tester.runAsync(
      () => page.db.customStatement(
        'CREATE TRIGGER full BEFORE UPDATE ON playlist_songs '
        "BEGIN SELECT RAISE(ABORT, 'database or disk is full'); END",
      ),
    );
    await tester.binding.handlePopRoute();
    await settle(tester);
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(await page.saved(), [0, 1, 2, 3, 4]);
    expect(find.textContaining('Couldn’t save'), findsOneWidget);
    await page.close();
  });

  testWidgets('sorted or filtered: says why, and "Use my order" turns both off', (tester) async {
    final page = await OrderPage.open(tester);
    await tester.tap(find.text('My order'));
    await settle(tester);
    await tester.tap(find.text('Title').last);
    await settle(tester);
    await tester.tap(find.text('Done'));
    await settle(tester);
    await page.drop(await page.hold(2));
    expect(page.isOn, isFalse);
    expect(find.text('Songs are sorted by title'), findsOneWidget);
    await tester.tap(find.text('Use my order'));
    await settle(tester);
    expect(find.text('My order'), findsOneWidget);
    await page.drop(await page.hold(2));
    expect(page.isOn, isTrue);
    await page.close();
  });

  testWidgets('with one song, holding selects', (tester) async {
    final page = await OrderPage.open(tester, songCount: 1);
    await page.drop(await page.hold(0));
    expect(page.isOn, isFalse);
    final container = ProviderScope.containerOf(pageContext(tester));
    expect(container.read(songSelectionProvider).selectedIds, [page.songs[0]]);
    await page.close();
  });
}
