import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/widgets/mini_player.dart';
import 'package:music_player/core/widgets/mini_player_song.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/player_bar/player_bar.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';

import '../../core/ui_test_kit.dart';
import 'player_test_kit.dart';

/// The titles of the first three made-up songs.
const _first = 'Paper Lanterns', _second = 'Blue Static', _third = 'Quiet Harbour';

const _halfSwipe = 60.0;
const _fullSwipe = 200.0;

/// A PNG of one pixel.
final _pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

/// Every song has its own cover; counts how often one is asked for.
class _CoverLibrary extends FakeLibraryService {
  _CoverLibrary({this.later}) : super(isPermissionGranted: true);

  /// Holds back the cover of song 2.
  final Completer<void>? later;
  final List<int> asked = [];

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async {
    asked.add(mediaStoreId);
    if (mediaStoreId == 2) await later?.future;
    return Uint8List.fromList(_pixel);
  }
}

void main() {
  setUpAll(loadAppFonts);

  Finder miniPlayer() => find.byType(MiniPlayer);

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
  }

  /// The mini player with [songCount] songs in the queue, on the one at [index], with the music
  /// paused.
  Future<PlayerHarness> start(
    WidgetTester tester, {
    int index = 1,
    int songCount = 3,
    RepeatMode repeat = RepeatMode.off,
    FakeLibraryService? library,
    FakePlayerService Function(PeriodicTimerFactory)? player,
    double textScale = 1,
    Brightness brightness = Brightness.light,
    TextDirection direction = TextDirection.ltr,
    bool isReduced = false,
    Size size = phoneSize,
  }) async {
    usePhoneWindow(tester, size: size);
    final h = (await tester.runAsync(() async {
      final h = await PlayerHarness.start(songCount: songCount, library: library, player: player);
      await h.controller.playSongs(h.songIds, listName: 'Rainy Day Mix', startIndex: index);
      await h.player.setRepeatMode(repeat);
      await h.player.pause();
      return h;
    }))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: themedApp(
          Directionality(
            textDirection: direction,
            child: Align(child: PlayerBar(onOpen: () {})),
          ),
          brightness: brightness,
          textScale: textScale,
          disableAnimations: isReduced,
        ),
      ),
    );
    await settle(tester);
    return h;
  }

  /// Moves the song by [distance]; the first few pixels of a finger only tell a drag from a tap.
  Future<TestGesture> dragBy(WidgetTester tester, double distance) async {
    final finger = await tester.startGesture(tester.getCenter(miniPlayer()));
    await finger.moveBy(Offset((kTouchSlop + 1) * distance.sign, 0));
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(Offset(distance / 10, 0), timeStamp: Duration(milliseconds: 50 * i));
      await tester.pump(const Duration(milliseconds: 16));
    }
    return finger;
  }

  /// Lets go after holding still, so that it is no flick.
  Future<void> letGo(WidgetTester tester, TestGesture finger) =>
      finger.up(timeStamp: const Duration(seconds: 2));

  /// Lets go of a full swipe and gives, for each frame until all is still, the titles that show in
  /// the capsule at rest or on their way.
  Future<List<Set<String>>> titlesAfterLettingGo(WidgetTester tester, TestGesture finger) async {
    await letGo(tester, finger);
    final frames = <Set<String>>[];
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (i % 4 == 0) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
      }
      final capsule = tester.getRect(miniPlayer());
      frames.add({
        for (final title in [_first, _second, _third])
          if (find.text(title).evaluate().isNotEmpty &&
              tester.getRect(find.text(title)).overlaps(capsule))
            title,
      });
    }
    return frames;
  }

  int currentIndex(PlayerHarness h) => h.player.state.currentIndex;

  testWidgets('dragged left a little, the next song comes in from the right', (tester) async {
    final h = await start(tester);
    final glass = tester.getRect(find.byType(GlassPane));
    final playButton = tester.getRect(find.byTooltip('Play'));
    final titleAtRest = tester.getTopLeft(find.text(_second));
    expect(find.text(_third), findsNothing);

    final finger = await dragBy(tester, -_halfSwipe);
    expect(find.text(_third), findsOneWidget);
    expect(find.text('Pretend Singer'), findsOneWidget);
    expect(find.text(_first), findsNothing);
    final playing = tester.widget<MiniPlayerSongRow>(find.byType(MiniPlayerSongRow).first);
    expect(playing.song.title, _second);
    // Exactly one page further, on the same lines and in the same look.
    final pageWidth = playButton.left - AppSpacing.xs - glass.left;
    expect(
      tester.getTopLeft(find.text(_third)) - tester.getTopLeft(find.text(_second)),
      offsetMoreOrLessEquals(Offset(pageWidth, 0), epsilon: 0.1),
    );
    expect(tester.getTopLeft(find.text(_second)).dx, closeTo(titleAtRest.dx - _halfSwipe, 0.1));
    expect(
      tester.widget<Text>(find.text(_third)).style,
      tester.widget<Text>(find.text(_second)).style,
    );
    expect(find.byType(SongCover), findsNWidgets(2));
    expect(tester.getRect(find.byType(GlassPane)), glass);
    expect(tester.getRect(find.byTooltip('Play')), playButton);

    await letGo(tester, finger);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(_second)), titleAtRest);
    expect(find.text(_third), findsNothing);
    expect(currentIndex(h), 1);
    expect(h.player.waitingPlays, isEmpty);
  });

  testWidgets('dragged right a little, the song before comes in from the left', (tester) async {
    final h = await start(tester);
    final finger = await dragBy(tester, _halfSwipe);
    expect(find.text(_first), findsOneWidget);
    expect(find.text('Made-up Band'), findsOneWidget);
    expect(find.text(_third), findsNothing);
    expect(
      tester.getTopLeft(find.text(_first)).dx,
      lessThan(tester.getTopLeft(find.text(_second)).dx),
    );
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    expect(find.text(_first), findsNothing);
    expect(currentIndex(h), 1);
  });

  for (final (distance, title, index) in [(-_fullSwipe, _third, 2), (_fullSwipe, _first, 0)]) {
    testWidgets('a full swipe to $title skips once and never shows the old song again', (
      tester,
    ) async {
      final h = await start(tester);
      final frames = await titlesAfterLettingGo(tester, await dragBy(tester, distance));
      expect(currentIndex(h), index);
      expect(h.player.waitingPlays, hasLength(1));
      expect(frames, everyElement(isNotEmpty));
      final arrived = frames.indexWhere((titles) => !titles.contains(_second));
      expect(arrived, inInclusiveRange(0, 12));
      expect(frames.skip(arrived), everyElement({title}));
      expect(tester.getTopLeft(find.text(title)).dx, greaterThan(0));
    });
  }

  testWidgets('the swiped-to song waits in its place for a slow player', (tester) async {
    late HeldQueuePlayer player;
    final h = await start(
      tester,
      player: (timer) => player = HeldQueuePlayer(periodicTimer: timer),
    );
    final hold = player.statesHold = Completer();
    final frames = await titlesAfterLettingGo(tester, await dragBy(tester, -_fullSwipe));
    expect(frames.last, {_third});
    expect(currentIndex(h), 2);
    // The state of the mini player is still of the song before.
    expect(h.container.read(miniPlayerViewModelProvider)?.title, _second);
    hold.complete();
    await settle(tester);
    expect(h.container.read(miniPlayerViewModelProvider)?.title, _third);
    expect(find.text(_third), findsOneWidget);
  });

  testWidgets('a player that does not follow: the playing song shows again', (tester) async {
    late HeldQueuePlayer player;
    await start(tester, player: (timer) => player = HeldQueuePlayer(periodicTimer: timer));
    player.statesHold = Completer();
    await letGo(tester, await dragBy(tester, -_fullSwipe));
    await tester.pumpAndSettle();
    expect(find.text(_third), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(_second), findsOneWidget);
    player.statesHold!.complete();
    await settle(tester);
  });

  testWidgets('two quick swipes go two songs on', (tester) async {
    final h = await start(tester, index: 0);
    await letGo(tester, await dragBy(tester, -_fullSwipe));
    await tester.pump(const Duration(milliseconds: 50)); // The first song is still on its way out.
    await letGo(tester, await dragBy(tester, -_fullSwipe));
    await tester.pumpAndSettle();
    await settle(tester);
    expect(currentIndex(h), 2);
    expect(find.text(_third), findsOneWidget);
    expect(tester.getTopLeft(find.byType(SongCover)).dx, 8);
  });

  testWidgets('last song, Repeat off: nothing comes in, and it springs back', (tester) async {
    final h = await start(tester, index: 2);
    final rest = tester.getTopLeft(find.text(_third)).dx;
    final finger = await dragBy(tester, -_fullSwipe);
    expect(find.byType(SongCover), findsOneWidget);
    expect(tester.getTopLeft(find.text(_third)).dx, closeTo(rest - _fullSwipe * 0.3, 0.1));
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text(_third)).dx, rest);
    expect(currentIndex(h), 2);
    expect(h.player.waitingPlays, isEmpty);
  });

  testWidgets('last song, Repeat all: the first song comes in', (tester) async {
    final h = await start(tester, index: 2, repeat: RepeatMode.all);
    final finger = await dragBy(tester, -_fullSwipe);
    expect(find.text(_first), findsOneWidget);
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    await settle(tester);
    expect(currentIndex(h), 0);
    expect(find.text(_first), findsOneWidget);
  });

  testWidgets('first song, Repeat all: the last song comes in from the left', (tester) async {
    final h = await start(tester, index: 0, repeat: RepeatMode.all);
    final finger = await dragBy(tester, _fullSwipe);
    expect(find.text(_third), findsOneWidget);
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    expect(currentIndex(h), 2);
  });

  testWidgets('Repeat one: a swipe still goes to the next song, and stops at the last', (
    tester,
  ) async {
    final h = await start(tester, repeat: RepeatMode.one);
    final finger = await dragBy(tester, -_fullSwipe);
    expect(find.text(_third), findsOneWidget);
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    await settle(tester);
    expect(currentIndex(h), 2);
    final atEnd = await dragBy(tester, -_fullSwipe);
    expect(find.byType(SongCover), findsOneWidget);
    await letGo(tester, atEnd);
    await tester.pumpAndSettle();
    expect(currentIndex(h), 2);
  });

  test('"previous" starts the song again after as long as the player does', () {
    expect(MiniPlayerViewModel.startsAgainAfterMs, FakePlayerService.restartThresholdMs);
  });

  testWidgets('more than 3 s in, going back shows the same song and starts it again', (
    tester,
  ) async {
    final h = await start(tester);
    await h.player.seekTo(3001);
    await settle(tester);
    final finger = await dragBy(tester, _fullSwipe);
    expect(find.text(_first), findsNothing);
    expect(find.text(_second), findsNWidgets(2));
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    expect(find.text(_second), findsOneWidget);
    expect((currentIndex(h), h.player.state.positionMs), (1, 0));
  });

  testWidgets('passing 3 s during the swipe: it still goes to the song it shows', (tester) async {
    final h = await start(tester);
    await h.player.seekTo(2900);
    await settle(tester);
    final finger = await dragBy(tester, _fullSwipe);
    expect(find.text(_first), findsOneWidget);
    await h.player.seekTo(3400);
    await settle(tester);
    expect(find.text(_first), findsOneWidget);
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    await settle(tester);
    expect(currentIndex(h), 0);
    expect(find.text(_first), findsOneWidget);
  });

  testWidgets('a queue of one song: no next, and back starts it again', (tester) async {
    final h = await start(tester, songCount: 1, index: 0);
    await h.player.seekTo(2000);
    await settle(tester);
    final next = await dragBy(tester, -_fullSwipe);
    expect(find.byType(SongCover), findsOneWidget);
    await letGo(tester, next);
    await tester.pumpAndSettle();
    expect(h.player.state.positionMs, 2000);

    final back = await dragBy(tester, _fullSwipe);
    expect(find.text(_first), findsNWidgets(2));
    await letGo(tester, back);
    await tester.pumpAndSettle();
    expect((currentIndex(h), h.player.state.positionMs), (0, 0));
    expect(find.text(_first), findsOneWidget);
  });

  testWidgets('the queue changes during a drag: the new next song shows and plays', (tester) async {
    final h = await start(tester, index: 0);
    final finger = await dragBy(tester, -_fullSwipe);
    expect(find.text(_second), findsOneWidget);
    await h.player.removeItem(1);
    await settle(tester);
    expect(find.text(_second), findsNothing);
    expect(find.text(_third), findsOneWidget);
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    await settle(tester);
    expect(h.player.state.currentSongId, h.songIds[2]);
    expect(find.text(_third), findsOneWidget);
  });

  testWidgets('the rest of the queue goes away during a drag: nothing to skip to', (tester) async {
    final h = await start(tester, songCount: 2, index: 0);
    final finger = await dragBy(tester, -_fullSwipe);
    await h.player.removeItem(1);
    await settle(tester);
    expect(find.text(_second), findsNothing);
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    expect(find.text(_first), findsOneWidget);
    expect(currentIndex(h), 0);
  });

  testWidgets('right-to-left: a drag to the right brings in the next song from the left', (
    tester,
  ) async {
    final h = await start(tester, direction: TextDirection.rtl);
    final finger = await dragBy(tester, _halfSwipe);
    expect(find.text(_third), findsOneWidget);
    expect(
      tester.getTopRight(find.text(_third)).dx,
      lessThan(tester.getTopLeft(find.text(_second)).dx),
    );
    await finger.moveBy(const Offset(_fullSwipe - _halfSwipe, 0));
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    await settle(tester);
    expect(currentIndex(h), 2);
    final back = await dragBy(tester, -_halfSwipe);
    expect(find.text(_second), findsOneWidget);
    await letGo(tester, back);
    await tester.pumpAndSettle();
  });

  testWidgets('without animations the song follows the finger, and the rest is at once', (
    tester,
  ) async {
    final h = await start(tester, isReduced: true);
    final rest = tester.getTopLeft(find.text(_second)).dx;
    final short = await dragBy(tester, -_halfSwipe);
    expect(find.text(_third), findsOneWidget);
    await letGo(tester, short);
    await tester.pump();
    expect(find.text(_third), findsNothing);
    expect(tester.getTopLeft(find.text(_second)).dx, rest);

    final full = await dragBy(tester, -_fullSwipe);
    await letGo(tester, full);
    await tester.pump();
    expect(find.text(_second), findsNothing);
    expect(tester.getTopLeft(find.text(_third)).dx, rest);
    await settle(tester);
    expect(currentIndex(h), 2);
  });

  for (final variant in themeVariants) {
    testWidgets('a half swipe on a narrow phone fits in ${variant.name}', (tester) async {
      final h = await start(
        tester,
        brightness: variant.brightness,
        textScale: variant.textScale,
        size: const Size(320, 640),
      );
      final height = tester.getSize(miniPlayer()).height;
      final finger = await dragBy(tester, -_halfSwipe);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(miniPlayer()).height, height);
      expect(tester.getTopLeft(find.text(_third)).dy, tester.getTopLeft(find.text(_second)).dy);
      await letGo(tester, finger);
      await tester.pumpAndSettle();
      expect(currentIndex(h), 1);
    });
  }

  testWidgets('the screen reader reads only the playing song', (tester) async {
    final handle = tester.ensureSemantics();
    await start(tester);
    final finger = await dragBy(tester, -_halfSwipe);
    expect(find.text(_third), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(_second)), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(_third)), findsNothing);
    expect(find.bySemanticsLabel(RegExp(_first)), findsNothing);
    await letGo(tester, finger);
    await tester.pumpAndSettle();
    handle.dispose();
  });

  testWidgets('covers and titles are loaded when the song changes, not during a swipe', (
    tester,
  ) async {
    final library = _CoverLibrary();
    await start(tester, library: library);
    expect(library.asked.toSet(), {1, 2, 3});
    final asked = library.asked.length;
    final rebuilt = <Type>{};
    final finger = await dragBy(tester, -20);
    // Decoded before it comes into view.
    final cover = find.descendant(
      of: find.byType(MiniPlayerSongRow).last,
      matching: find.byType(RawImage),
    );
    expect(tester.widget<RawImage>(cover).image, isNotNull);
    debugOnRebuildDirtyWidget = (element, _) => rebuilt.add(element.widget.runtimeType);
    addTearDown(() => debugOnRebuildDirtyWidget = null);
    for (var i = 0; i < 10; i++) {
      await finger.moveBy(const Offset(-5, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    debugOnRebuildDirtyWidget = null;
    expect(rebuilt, {AnimatedBuilder});
    expect(library.asked, hasLength(asked));
    await letGo(tester, finger);
    await tester.pumpAndSettle();
  });

  testWidgets('the old cover does not come back while the new one is slow', (tester) async {
    final later = Completer<void>();
    final h = await start(tester, index: 0, library: _CoverLibrary(later: later));
    await letGo(tester, await dragBy(tester, -_fullSwipe));
    await tester.pumpAndSettle();
    await settle(tester);
    await tester.pump(const Duration(seconds: 2));
    String shownSong() => tester.widget<SongCover>(find.byType(SongCover)).art.seedKey;
    expect(find.text(_second), findsOneWidget);
    expect(shownSong(), '${h.songIds[1]}');
    later.complete();
    await settle(tester);
    expect(tester.widget<SongCover>(find.byType(SongCover)).art.artworkBytes, isNotNull);
    expect(shownSong(), '${h.songIds[1]}');
  });

  testWidgets('a changed title of the next song shows in the swipe', (tester) async {
    final h = await start(tester);
    await tester.runAsync(
      () => h.container.read(libraryRepositoryProvider).updateSongRows({
        h.songIds[2]: const SongsCompanion(title: Value('New Name')),
      }),
    );
    await settle(tester);
    final finger = await dragBy(tester, -_halfSwipe);
    expect(find.text('New Name'), findsOneWidget);
    await letGo(tester, finger);
    await tester.pumpAndSettle();
  });
}
