import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/features/player_bar/player_bar.dart';

import '../../core/ui_test_kit.dart';
import 'player_test_kit.dart';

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

    MiniPlayerViewState? viewState() =>
        h.container.read(miniPlayerViewModelProvider);
    MiniPlayerViewModel viewModel() =>
        h.container.read(miniPlayerViewModelProvider.notifier);

    test('is null while the queue is empty', () async {
      await pumpEventQueue();
      expect(viewState(), isNull);
    });

    test('shows the current song, then its progress', () async {
      await h.controller.playSongs(
        ids,
        listName: 'Rainy Day Mix',
        startIndex: 1,
      );
      await pumpEventQueue();
      expect(viewState()?.title, 'Blue Static');
      expect(viewState()?.artist, 'Imaginary Duo');
      expect(viewState()?.isPlaying, isTrue);
      expect(viewState()?.progress, 0);

      h.timers.fire(40); // 20 s of the 200 s song.
      await pumpEventQueue();
      expect(viewState()?.progress, closeTo(0.1, 1e-9));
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
  });

  group('PlayerBar', () {
    setUpAll(loadAppFonts);

    Future<PlayerHarness> start(
      WidgetTester tester, {
      required bool playSomething,
    }) async {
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
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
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
  });
}
