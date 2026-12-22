import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/features/queue/dropped_song.dart';
import 'package:music_player/features/queue/queue_page.dart';
import 'package:music_player/features/queue/queue_row.dart';
import 'package:music_player/features/queue/queue_view_model.dart';

import '../../core/ui_test_kit.dart';
import '../player_bar/player_test_kit.dart';
import 'queue_test_kit.dart';

/// A song dropped on the Queue page, while the player still moves it.
void main() {
  setUpAll(loadAppFonts);

  late HeldQueuePlayer player;
  late PlayerHarness h;

  /// Paper Lanterns plays; next are Blue Static, Quiet Harbour, Neon Orchard, Velvet Tram and
  /// Copper Moth.
  Future<void> show(WidgetTester tester) async {
    usePhoneWindow(tester);
    h = (await tester.runAsync(() async {
      final h = await startQueueHarness(
        songCount: 6,
        player: (timer) => player = HeldQueuePlayer(periodicTimer: timer),
      );
      await h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix');
      await h.player.pause();
      return h;
    }))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(container: h.container, child: themedApp(const QueuePage())),
    );
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pumpAndSettle();
    }
    await tester.scrollUntilVisible(find.text('Copper Moth'), 100);
    await tester.pumpAndSettle();
  }

  /// The songs as the user sees them from top to bottom, also the one that glides to its place.
  List<String> shown(WidgetTester tester) {
    double topOf(Element row) => (row.renderObject! as RenderBox).localToGlobal(Offset.zero).dy;
    final rows = find.byType(QueueRow).evaluate().toList()
      ..sort((a, b) => topOf(a).compareTo(topOf(b)));
    return [for (final row in rows) (row.widget as QueueRow).entry.song.title];
  }

  /// Draws half a second frame by frame: [titles] stay in this order in each, and nothing else is
  /// there at the end.
  Future<void> expectEachFrame(WidgetTester tester, List<String> titles) async {
    for (var frame = 0; frame < 30; frame++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
      await tester.pump(const Duration(milliseconds: 16));
      expect(shown(tester).where(titles.contains), titles, reason: 'frame $frame');
    }
    expect(shown(tester), titles);
  }

  Offset handleOf(WidgetTester tester, String title) {
    final row = find.ancestor(of: find.text(title), matching: find.byType(QueueRow));
    return tester.getCenter(
      find.descendant(of: row, matching: find.byIcon(AppIcons.dragIndicator)),
    );
  }

  Future<TestGesture> lift(WidgetTester tester, String title) async {
    final gesture = await tester.startGesture(handleOf(tester, title));
    await tester.pump(const Duration(milliseconds: 100));
    return gesture;
  }

  /// Moves the held song [rows] places down (up when negative).
  Future<void> carry(WidgetTester tester, TestGesture gesture, int rows) async {
    final rowHeight = tester.getSize(find.byType(QueueRow).first).height;
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, rows * rowHeight / 10));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> drop(WidgetTester tester, String title, int rows) async {
    final gesture = await lift(tester, title);
    await carry(tester, gesture, rows);
    await gesture.up();
  }

  /// Until the dropped song reached its place.
  Future<void> glide(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pump();
  }

  List<int> ids(List<int> places) => [for (final place in places) h.songIds[place]];

  for (final songEnds in [false, true]) {
    final when = songEnds ? 'after the next song started' : 'in the same song';
    testWidgets('a song dropped $when stays there until the player moved it', (tester) async {
      await show(tester);
      player.moveHold = Completer();
      final gesture = await lift(tester, 'Velvet Tram');
      await carry(tester, gesture, -2);
      if (songEnds) await tester.runAsync(player.skipToNext);
      await gesture.up();
      final order = [
        if (!songEnds) 'Blue Static',
        'Velvet Tram',
        'Quiet Harbour',
        'Neon Orchard',
        'Copper Moth',
      ];
      await expectEachFrame(tester, order);
      expect(h.queue, h.songIds, reason: 'the player has not moved it yet');
      player.moveHold!.complete();
      await expectEachFrame(tester, order);
      expect(h.queue, ids([0, 1, 4, 2, 3, 5]));
    });
  }

  testWidgets('a dropped song stays there also when the player tells of the move late', (
    tester,
  ) async {
    await show(tester);
    player.statesHold = Completer();
    await drop(tester, 'Velvet Tram', -2);
    const order = ['Blue Static', 'Velvet Tram', 'Quiet Harbour', 'Neon Orchard', 'Copper Moth'];
    await expectEachFrame(tester, order);
    expect(h.queue, ids([0, 1, 4, 2, 3, 5]));
    player.statesHold!.complete();
    await expectEachFrame(tester, order);
  });

  testWidgets('a move that fails brings the real order back', (tester) async {
    await show(tester);
    player
      ..moveHold = Completer()
      ..moveFailure = StateError('No player');
    // The app reports it, as any error nobody waits for.
    final errors = <Object>[];
    await runZonedGuarded(() async {
      await drop(tester, 'Velvet Tram', -2);
      await glide(tester);
    }, (error, _) => errors.add(error));
    await expectEachFrame(tester, const [
      'Blue Static',
      'Velvet Tram',
      'Quiet Harbour',
      'Neon Orchard',
      'Copper Moth',
    ]);
    player.moveHold!.complete();
    await expectEachFrame(tester, const [
      'Blue Static',
      'Quiet Harbour',
      'Neon Orchard',
      'Velvet Tram',
      'Copper Moth',
    ]);
    expect(errors, [isStateError]);
  });

  testWidgets('a song dropped in its old place shows the queue as it is', (tester) async {
    await show(tester);
    final gesture = await lift(tester, 'Velvet Tram');
    await carry(tester, gesture, -1);
    await tester.runAsync(player.skipToNext);
    await carry(tester, gesture, 1);
    await gesture.up();
    await expectEachFrame(tester, const [
      'Quiet Harbour',
      'Neon Orchard',
      'Velvet Tram',
      'Copper Moth',
    ]);
    expect(h.queue, h.songIds);
  });

  testWidgets('songs that start or go while the player moves one leave the page at once', (
    tester,
  ) async {
    await show(tester);
    player.moveHold = Completer();
    await drop(tester, 'Velvet Tram', -2);
    await glide(tester);
    await tester.runAsync(player.skipToNext);
    await expectEachFrame(tester, const [
      'Velvet Tram',
      'Quiet Harbour',
      'Neon Orchard',
      'Copper Moth',
    ]);
    await tester.runAsync(() => player.removeItem(5));
    await expectEachFrame(tester, const ['Velvet Tram', 'Quiet Harbour', 'Neon Orchard']);
    player.moveHold!.complete();
    await expectEachFrame(tester, const ['Velvet Tram', 'Quiet Harbour', 'Neon Orchard']);
    expect(h.queue, ids([0, 1, 4, 2, 3]));
  });

  testWidgets('two songs dropped quickly both stay where they were dropped', (tester) async {
    await show(tester);
    player.moveHold = Completer();
    await drop(tester, 'Velvet Tram', -2);
    await glide(tester);
    await drop(tester, 'Copper Moth', -3);
    const order = ['Blue Static', 'Copper Moth', 'Velvet Tram', 'Quiet Harbour', 'Neon Orchard'];
    await expectEachFrame(tester, order);
    player.moveHold!.complete();
    await expectEachFrame(tester, order);
    expect(h.queue, ids([0, 1, 5, 4, 2, 3]));
  });

  testWidgets('a second drag that begins while the first song glides is not ended with it', (
    tester,
  ) async {
    await show(tester);
    await drop(tester, 'Velvet Tram', -2);
    await tester.pump(const Duration(milliseconds: 16));
    // Down and moved before the next frame.
    final gesture = await tester.startGesture(handleOf(tester, 'Copper Moth'));
    await gesture.moveBy(const Offset(0, -30));
    await tester.pump();
    await tester.runAsync(player.skipToNext);
    await tester.pump(const Duration(milliseconds: 100));
    expect(shown(tester), contains('Blue Static'), reason: 'the rows wait for the finger');
    await gesture.up();
    await tester.pumpAndSettle();
    expect(shown(tester), isNot(contains('Blue Static')));
  });

  testWidgets('the page can close while the player moves a song', (tester) async {
    await show(tester);
    player.moveHold = Completer();
    await drop(tester, 'Velvet Tram', -2);
    await glide(tester);
    await tester.pumpWidget(const SizedBox());
    player.moveHold!.complete();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
    expect(h.queue, ids([0, 1, 4, 2, 3, 5]));
  });

  group('a song that is in the queue twice', () {
    QueueEntry at(int queueIndex, int songId) => QueueEntry(
      queueIndex: queueIndex,
      song: Song(
        id: songId,
        mediaStoreId: songId,
        path: '',
        relativePath: '',
        fileName: '',
        title: 'Made-up Song $songId',
        artist: '',
        album: '',
        albumArtist: '',
        albumId: 0,
        durationMs: 0,
        mimeType: '',
        sizeBytes: 0,
        dateAddedSec: 0,
        dateModifiedSec: 0,
        isMissing: false,
      ),
    );
    final before = [at(1, 10), at(2, 20), at(3, 30), at(4, 20)];
    // The first copy of song 20, dropped below song 30.
    final dropped = DroppedSong(before[1], above: [before[0], before[2]], below: [before[3]]);

    test('goes to its place, the other copy stays', () {
      expect(dropped.placedIn(before), [before[0], before[2], before[1], before[3]]);
    });

    test('is not moved again once the player moved it', () {
      final moved = [at(1, 10), at(2, 30), at(3, 20), at(4, 20)];
      expect(dropped.placedIn(moved), moved);
    });
  });
}
