import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/service_queue_wiring.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/features/queue/queue_page.dart';
import 'package:music_player/platform/models.dart';

import '../core/ui_test_kit.dart';
import '../features/player_bar/player_test_kit.dart';
import '../features/queue/queue_test_kit.dart';

/// The home-screen widget's and Android Auto's "Shuffle all" replace the queue inside the Kotlin
/// service. The app must follow (the Kotlin side tells it: extras/QueueReplacements).
void main() {
  setUpAll(loadAppFonts);

  late PlayerHarness h;

  /// The queue page in an app whose root navigator is the one the wiring reads its wording from.
  Future<void> start(WidgetTester tester) async {
    usePhoneWindow(tester);
    h = (await tester.runAsync(() => startQueueHarness(songCount: 8)))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          navigatorKey: h.container.read(rootNavigatorKeyProvider),
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: QueuePage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Lets the futures of the wiring (drift, the fake player) and the frames that follow finish.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    await tester.pumpAndSettle();
  }

  /// What the service queues: every song, last to first (a made-up "random" order).
  Future<(ServiceQueueChange, List<QueueItem>)> serviceShuffle(ServiceQueueSource source) async {
    final ids = h.songIds.reversed.toList();
    final songs = await h.container.read(libraryRepositoryProvider).songsByIds(ids);
    return (
      ServiceQueueChange(songIds: ids, source: source),
      [for (final id in ids) queueItemForSong(songs.firstWhere((song) => song.id == id))],
    );
  }

  testWidgets('while the app runs, a widget Shuffle all makes the session and the queue page '
      'show the whole library shuffled', (tester) async {
    await start(tester);
    await tester.runAsync(
      () => h.controller.playSongs(h.songIds.sublist(0, 3), listName: 'Rainy Day Mix'),
    );
    await tester.runAsync(() => h.controller.playNext(h.songIds[5]));
    h.container.read(serviceQueueSyncProvider);
    await tester.pumpAndSettle();
    expect(find.text('Playing from Rainy Day Mix'), findsOneWidget);
    expect(h.session.addedByYouSongIds, isNotEmpty);

    final (change, items) = await tester
        .runAsync(() => serviceShuffle(ServiceQueueSource.widgetShuffleAll))
        .then((value) => value!);
    h.player.emitQueueChange(change, items: items);
    await settle(tester);

    expect(h.session.listName, 'Whole library');
    expect(h.session.isWholeLibrary, isTrue);
    expect(h.session.shuffleKind, ShuffleKind.random);
    expect(h.session.source, ListSource.library);
    expect(h.session.listSongIds.toSet(), h.songIds.toSet());
    expect(h.session.addedByYouSongIds, isEmpty);
    expect(h.session.addedToEndSongIds, isEmpty);
    expect(h.queue, h.songIds.reversed.toList(), reason: 'the service queue is left as it is');
    expect(find.text('Playing from Whole library'), findsOneWidget);
    expect(find.text('Shuffle is on'), findsOneWidget);
  });

  testWidgets('Android Auto\'s Shuffle all is handled the same way', (tester) async {
    await start(tester);
    h.container.read(serviceQueueSyncProvider);
    final (change, items) = await tester
        .runAsync(() => serviceShuffle(ServiceQueueSource.carShuffleAll))
        .then((value) => value!);
    h.player.emitQueueChange(change, items: items);
    await settle(tester);

    expect(h.session.listName, 'Whole library');
    expect(h.session.isShuffleOn, isTrue);
  });

  testWidgets('turning shuffle off afterwards puts the library order back', (tester) async {
    await start(tester);
    h.container.read(serviceQueueSyncProvider);
    final (change, items) = await tester
        .runAsync(() => serviceShuffle(ServiceQueueSource.widgetShuffleAll))
        .then((value) => value!);
    h.player.emitQueueChange(change, items: items);
    await settle(tester);

    await tester.runAsync(() => h.controller.setShuffle(ShuffleKind.off));

    expect(h.session.isShuffleOn, isFalse);
    // The current song (the first of the service's queue) stays; the rest follow in library order.
    expect(h.queue.first, h.songIds.last);
    final libraryOrder = h.session.listSongIds.where((id) => id != h.songIds.last);
    expect(h.queue.skip(1), libraryOrder);
    expect(h.queue.skip(1), isNot(h.songIds.reversed.skip(1)), reason: 'not the service order');
  });

  testWidgets('a change made while the app was closed is taken at start-up when the queue still '
      'holds it', (tester) async {
    await start(tester);
    final (change, items) = await tester
        .runAsync(() => serviceShuffle(ServiceQueueSource.widgetShuffleAll))
        .then((value) => value!);
    await tester.runAsync(() => h.player.setQueue(items));
    h.player.leaveQueueChange(change);

    h.container.read(serviceQueueSyncProvider);
    await settle(tester);

    expect(h.session.listName, 'Whole library');
    expect(h.session.shuffleKind, ShuffleKind.random);
    expect(await h.player.takeQueueChange(), isNull, reason: 'taken once');
  });

  testWidgets('a waiting change is ignored when another list is playing now', (tester) async {
    await start(tester);
    final (change, _) = await tester
        .runAsync(() => serviceShuffle(ServiceQueueSource.carShuffleAll))
        .then((value) => value!);
    await tester.runAsync(
      () => h.controller.playSongs(h.songIds.sublist(0, 2), listName: 'Rainy Day Mix'),
    );
    h.player.leaveQueueChange(change);

    h.container.read(serviceQueueSyncProvider);
    await settle(tester);

    expect(h.session.listName, 'Rainy Day Mix');
    expect(h.session.isShuffleOn, isFalse);
  });

  group('a list started from Android Auto', () {
    Future<List<QueueItem>> itemsOf(List<int> ids) async {
      final songs = await h.container.read(libraryRepositoryProvider).songsByIds(ids);
      return [for (final id in ids) queueItemForSong(songs.firstWhere((song) => song.id == id))];
    }

    ServiceQueueChange carList(List<int> songIds, ListSource source, {int? id, String? name}) =>
        ServiceQueueChange(
          songIds: songIds,
          source: ServiceQueueSource.carList,
          list: (source: source, id: id, name: name),
        );

    testWidgets('is the list that plays in the app, and Shuffle works on it', (tester) async {
      await start(tester);
      await tester.runAsync(
        () => h.controller.playSongs(h.songIds.sublist(0, 3), listName: 'Rainy Day Mix'),
      );
      h.container.read(serviceQueueSyncProvider);
      final ids = h.songIds.sublist(3);
      final items = (await tester.runAsync(() => itemsOf(ids)))!;
      h.player.emitQueueChange(
        carList(ids, ListSource.playlist, id: 9, name: 'Road trip'),
        items: items,
      );
      await settle(tester);

      expect(find.text('Playing from Road trip'), findsOneWidget);
      expect((h.session.source, h.session.listId), (ListSource.playlist, 9));
      expect(h.session.isShuffleOn, isFalse);
      expect(h.queue, ids, reason: 'the queue is left as it is');

      await tester.runAsync(() => h.controller.setShuffle(ShuffleKind.random));
      expect(h.queue.toSet(), ids.toSet());
      await tester.runAsync(() => h.controller.setShuffle(ShuffleKind.off));
      expect(h.queue, ids);
    });

    testWidgets('has the name it has when it is started in the app', (tester) async {
      await start(tester);
      h.container.read(serviceQueueSyncProvider);
      final ids = h.songIds.sublist(0, 2);
      final items = (await tester.runAsync(() => itemsOf(ids)))!;
      for (final (source, name, shown) in [
        (ListSource.favourites, null, 'Favourites'),
        (ListSource.recentlyPlayed, null, 'Recently played'),
        (ListSource.folder, 'Anime/OST', 'Anime/OST'),
        (ListSource.folder, '', '(Music root)'),
        (ListSource.artist, '', 'Unknown artist'),
        (ListSource.search, null, 'Search'),
        (ListSource.search, 'glass harbour', 'Search “glass harbour”'),
        (ListSource.other, 'Ember Road', 'Ember Road'),
      ]) {
        h.player.emitQueueChange(carList(ids, source, name: name), items: items);
        await settle(tester);
        expect((h.session.source, h.session.listName), (source, shown));
      }
    });

    testWidgets('while the app was closed and Android ended it: right after the saved queue is '
        'back, without the songs that are gone', (tester) async {
      await start(tester);
      final ids = h.songIds.sublist(2, 6);
      final left = [ids[0], ids[2], ids[3]];
      final items = (await tester.runAsync(() => itemsOf(left)))!;
      h.player
        ..savedQueue = (items: items, index: 1, positionMs: 0, repeatMode: RepeatMode.off)
        ..leaveQueueChange(carList(ids, ListSource.smartPlaylist, id: 4, name: 'Calm evenings'));
      h.container.invalidate(playerControllerProvider);
      h.container.read(serviceQueueSyncProvider);
      await settle(tester);

      expect(h.queue, left);
      expect(h.session.listName, 'Calm evenings');
      expect((h.session.source, h.session.listId), (ListSource.smartPlaylist, 4));
    });
  });
}
