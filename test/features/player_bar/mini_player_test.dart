import 'dart:async';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';
import 'package:music_player/features/now_playing/shown_song.dart';
import 'package:music_player/features/player_bar/player_bar.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_library_service.dart';

import '../../core/ui_test_kit.dart';
import 'player_test_kit.dart';

/// Gives every song the same [cover], which a test can change.
class _CoverLibrary extends FakeLibraryService {
  _CoverLibrary() : super(isPermissionGranted: true);

  Uint8List cover = Uint8List.fromList([1]);

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async => cover;
}

/// Song 1 has a cover at once, the others when [later] is completed.
class _SlowCoverLibrary extends FakeLibraryService {
  _SlowCoverLibrary() : super(isPermissionGranted: true);

  final Uint8List first = Uint8List.fromList([1]);
  final Completer<Uint8List?> later = Completer();

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async =>
      mediaStoreId == 1 ? first : await later.future;
}

void main() {
  group('MiniPlayerViewModel', () {
    late PlayerHarness h;
    late List<int> ids;

    setUp(() async {
      h = await PlayerHarness.start(songCount: 3);
      ids = h.songIds;
      h.container.listen(miniPlayerViewModelProvider, (_, _) {});
    });
    tearDown(() => h.dispose());

    MiniPlayerViewState? viewState() => h.container.read(miniPlayerViewModelProvider);
    MiniPlayerViewModel viewModel() => h.container.read(miniPlayerViewModelProvider.notifier);

    test('Next and at once Previous: shows the song that is current', () async {
      await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
      await h.player.pause();
      await pumpEventQueue();
      final viewModel = h.container.read(miniPlayerViewModelProvider.notifier);
      final title = h.container.read(miniPlayerViewModelProvider)?.title;
      // The second tap comes while the row of the next song is still being read.
      await viewModel.skipNext();
      await viewModel.skipPrevious();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(h.player.state.currentSongId, ids[0]);
      expect(h.container.read(miniPlayerViewModelProvider)?.title, title);
    });

    test('is null while the queue is empty', () async {
      await pumpEventQueue();
      expect(viewState(), isNull);
    });

    test('shows the current song, then its progress', () async {
      await h.controller.playSongs(ids, listName: 'Rainy Day Mix', startIndex: 1);
      await pumpEventQueue();
      expect(viewState()?.title, 'Blue Static');
      expect(viewState()?.artist, 'Imaginary Duo');
      expect(viewState()?.isPlaying, isTrue);
      expect(viewModel().progress.value, 0);

      h.timers.fire(40); // 20 s of the 200 s song.
      await pumpEventQueue();
      expect(viewModel().progress.value, closeTo(0.1, 1e-9));
    });

    test('no progress while the length is not known, then that of the saved length', () async {
      await h.db.customUpdate('UPDATE songs SET duration_ms = 0', updates: {h.db.songs});
      await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
      h.timers.fire(40); // 20 s
      await pumpEventQueue();
      expect(h.player.state.positionMs, 20000);
      expect(viewModel().progress.value, 0);

      await h.db.songQueries.fillInLengths({ids[0]: 80000});
      await pumpEventQueue();
      expect(viewModel().progress.value, closeTo(0.25, 1e-9));
    });

    test('playPause pauses and plays; skip moves between songs', () async {
      await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
      await pumpEventQueue();

      await viewModel().playPause();
      await pumpEventQueue();
      expect(h.player.state.isPlaying, isFalse);
      expect(viewState()?.isPlaying, isFalse);

      await viewModel().playPause();
      await pumpEventQueue();
      expect(viewState()?.isPlaying, isTrue);

      await viewModel().skipNext();
      await pumpEventQueue();
      expect(viewState()?.title, 'Blue Static');

      await viewModel().skipPrevious();
      await pumpEventQueue();
      expect(viewState()?.title, 'Paper Lanterns');
    });

    test('goes back to null when the queue is cleared', () async {
      await h.controller.playSongs(ids, listName: 'Rainy Day Mix');
      await pumpEventQueue();
      expect(viewState(), isNotNull);
      await h.player.setQueue(const []);
      await pumpEventQueue();
      expect(viewState(), isNull);
    });

    for (final cover in [
      Uint8List.fromList([2]),
      null,
    ]) {
      final kind = cover == null ? 'no cover' : 'a cover';
      test('Next: the new title does not wait for the song\'s cover ($kind)', () async {
        final library = _SlowCoverLibrary();
        final slow = await PlayerHarness.start(songCount: 3, library: library);
        addTearDown(slow.dispose);
        slow.container.listen(miniPlayerViewModelProvider, (_, _) {});
        MiniPlayerViewState mini() => slow.container.read(miniPlayerViewModelProvider)!;
        await slow.controller.playSongs(slow.songIds, listName: 'Rainy Day Mix');
        await pumpEventQueue();
        final before = mini();
        await slow.container.read(miniPlayerViewModelProvider.notifier).skipNext();
        await pumpEventQueue();
        expect(mini().title, 'Blue Static');
        expect(
          mini().cover,
          before.cover,
          reason: 'the old cover stays until the new one is there',
        );
        library.later.complete(cover);
        await pumpEventQueue();
        expect(mini().cover.artworkBytes, cover);
        expect(mini().cover.title, 'Blue Static');
      });
    }

    test('a changed title and cover of the playing song show here and on Now playing', () async {
      final library = _CoverLibrary();
      final edited = await PlayerHarness.start(songCount: 3, library: library);
      addTearDown(edited.dispose);
      final songId = edited.songIds.first;
      edited.container.listen(miniPlayerViewModelProvider, (_, _) {});
      edited.container.listen(nowPlayingSongProvider(songId), (_, _) {});
      edited.container.listen(shownCoverProvider, (_, _) {});
      await edited.controller.playSongs(edited.songIds, listName: 'Rainy Day Mix');
      await pumpEventQueue();

      await edited.container.read(libraryRepositoryProvider).updateSongRows({
        songId: const SongsCompanion(title: Value('New Name')),
      });
      await pumpEventQueue();
      MiniPlayerViewState mini() => edited.container.read(miniPlayerViewModelProvider)!;
      NowPlayingSong page() => edited.container.read(nowPlayingSongProvider(songId)).requireValue;
      expect(mini().title, 'New Name');
      expect(page().song.title, 'New Name');

      // As the tag editor does after a cover change, once the rows are saved.
      library.cover = Uint8List.fromList([2]);
      edited.container.read(artworkCacheProvider).clear();
      edited.container.invalidate(artworkProvider);
      await pumpEventQueue();
      expect(mini().cover.artworkBytes, library.cover);
      expect(edited.container.read(shownCoverProvider)?.artworkBytes, library.cover);
    });
  });

  group('PlayerBar', () {
    setUpAll(loadAppFonts);

    Future<PlayerHarness> start(WidgetTester tester, {required bool playSomething}) async {
      final h = (await tester.runAsync(() async {
        final h = await PlayerHarness.start(songCount: 3);
        if (playSomething) {
          await h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix');
        }
        return h;
      }))!;
      addTearDown(() => tester.runAsync(h.dispose));
      return h;
    }

    Future<void> settle(WidgetTester tester) async {
      for (var i = 0; i < 3; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump();
      }
    }

    testWidgets('shows nothing while the queue is empty', (tester) async {
      usePhoneWindow(tester);
      final h = await start(tester, playSomething: false);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: themedApp(PlayerBar(onOpen: () {})),
        ),
      );
      await settle(tester);
      expect(find.byType(MiniPlayer), findsNothing);
    });

    for (final variant in themeVariants) {
      testWidgets('shows the playing song in ${variant.name}', (tester) async {
        usePhoneWindow(tester);
        final h = await start(tester, playSomething: true);
        var opened = 0;
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: h.container,
            child: themedApp(
              PlayerBar(onOpen: () => opened++),
              brightness: variant.brightness,
              textScale: variant.textScale,
            ),
          ),
        );
        await settle(tester);
        expect(find.byType(MiniPlayer), findsOneWidget);
        expect(find.text('Paper Lanterns'), findsOneWidget);
        expect(find.text('Made-up Band'), findsOneWidget);
        expect(find.byTooltip('Pause'), findsOneWidget);
        await expectAccessibleTapTargets(tester);

        await tester.tap(find.text('Paper Lanterns'));
        await tester.pumpAndSettle();
        expect(opened, 1);

        await tester.tap(find.byTooltip('Pause'));
        await settle(tester);
        expect(h.player.state.isPlaying, isFalse);
        expect(find.byTooltip('Play'), findsOneWidget);
      });
    }

    testWidgets('while music plays, only the light changes, and only by whole pixels', (
      tester,
    ) async {
      // 200 pixels for a song of 200 s: the light moves by half a pixel every 500 ms.
      usePhoneWindow(tester, size: const Size(200, 400), pixelRatio: 1);
      final h = await start(tester, playSomething: true);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: h.container,
          child: themedApp(PlayerBar(onOpen: () {})),
        ),
      );
      await settle(tester);
      h.timers.fire(160); // Past the round end, where the light keeps its smallest width.
      await tester.pumpAndSettle();

      final rebuilt = <Type>[];
      debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget.runtimeType);
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      var frames = 0;
      for (var tick = 0; tick < 40; tick++) {
        h.timers.fire();
        await tester.idle();
        if (!tester.binding.hasScheduledFrame) continue;
        frames++;
        await tester.pump();
      }
      debugOnRebuildDirtyWidget = null;
      expect(rebuilt, isEmpty);
      expect(frames, 20);
    });
  });
}
