import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/widgets/ai_tag_chip.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/now_playing_background.dart';
import 'package:music_player/features/now_playing/now_playing_cover.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import 'now_playing_test_kit.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';

/// Song 1 has a cover at once, the others when their load is completed.
class _SlowCovers extends FakeLibraryService {
  _SlowCovers() : super(isPermissionGranted: true);

  final Uint8List first = base64Decode(_png);
  final Map<int, Completer<Uint8List?>> _loads = {};

  Completer<Uint8List?> loadOf(int mediaStoreId) => _loads.putIfAbsent(mediaStoreId, Completer.new);

  @override
  Future<Uint8List?> loadArtwork(int mediaStoreId, int sizePx) async =>
      mediaStoreId == 1 ? first : await loadOf(mediaStoreId).future;
}

/// Now playing while one song gives way to the next: no gap, and no default cover in between.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late FakePlayerService player;
  late _SlowCovers covers;

  setUpAll(loadAppFonts);

  /// The page on song 1, playing, everything loaded.
  Future<void> open(WidgetTester tester, {Widget page = const NowPlayingPage()}) async {
    usePhoneWindow(tester);
    await tester.runAsync(() async => (db, ids) = await nowPlayingDatabase());
    player = idlePlayer();
    covers = _SlowCovers();
    await player.setQueue([for (var i = 0; i < 3; i++) queueItem(ids[i], title: madeUpTitles[i])]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          playerServiceProvider.overrideWithValue(player),
          libraryServiceProvider.overrideWithValue(covers),
          nowPlayingHostProvider.overrideWithValue(RecordingNowPlayingHost()),
          aiEnabledProvider.overrideWithValue(true),
        ],
        child: themedApp(page, disableAnimations: true),
      ),
    );
    await _frames(tester, () {});
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
    player.dispose();
    await tester.pump(const Duration(seconds: 5)); // Lets snackbar timers end.
  }

  /// The big cover, or the small one beside the title.
  CoverArt cover(WidgetTester tester) => tester
      .widget<SongCover>(
        find.descendant(of: find.byType(NowPlayingCover), matching: find.byType(SongCover)).last,
      )
      .art;

  final changes = <String, Future<void> Function(WidgetTester)>{
    'Next': (tester) => tester.tap(find.byTooltip('Next')),
    'the end of the song, or a tap in the queue': (_) => player.skipToIndex(1),
  };
  for (final MapEntry(key: name, value: change) in changes.entries) {
    testWidgets('$name: title at once, the old cover until the new one is there', (tester) async {
      await open(tester);
      final before = cover(tester);
      expect(before.artworkBytes, covers.first);
      final buttonsTop = tester.getTopLeft(find.bySemanticsLabel('Pause'));

      await change(tester);
      await _frames(tester, () {
        final titles = [for (final title in madeUpTitles.take(2)) ...find.text(title).evaluate()];
        expect(titles, hasLength(1), reason: 'one title, the old or the new one');
        expect(find.text('Unknown artist'), findsNothing);
        expect(cover(tester), before);
        expect(find.byType(AiTagChip), findsOneWidget);
        expect(find.bySemanticsLabel('Pause'), findsOneWidget);
        expect(tester.getTopLeft(find.bySemanticsLabel('Pause')), buttonsTop);
      });
      expect(find.text('Glass River'), findsOneWidget, reason: 'it does not wait for the cover');
      expect(find.text('Made-Up Artist 2'), findsOneWidget);

      final next = base64Decode(_png);
      covers.loadOf(2).complete(next);
      await _frames(tester, () {});
      expect(cover(tester).artworkBytes, same(next));
      final background = tester.widget<NowPlayingBackground>(find.byType(NowPlayingBackground));
      expect(background.art?.title, 'Glass River');
      await close(tester);
    });
  }

  testWidgets('a song without a cover gets its default cover once that is known', (tester) async {
    await open(tester);
    final before = cover(tester);
    await player.skipToNext();
    await _frames(tester, () => expect(cover(tester), before));
    covers.loadOf(2).complete(null);
    await _frames(tester, () => expect(cover(tester).title, isNotEmpty));
    expect(cover(tester).artworkBytes, isNull);
    expect(cover(tester).title, 'Glass River');
    // And back: the first song's cover, never the letter of a song without a name.
    await player.skipToPrevious();
    await _frames(tester, () => expect(cover(tester).title, isNotEmpty));
    expect(cover(tester).artworkBytes, covers.first);
    await close(tester);
  });

  testWidgets('a cover that can\'t be loaded counts as none', (tester) async {
    await open(tester);
    await player.skipToNext();
    await _frames(tester, () {});
    covers.loadOf(2).completeError(Exception('made-up failure'));
    await _frames(tester, () {});
    expect(find.text('Glass River'), findsOneWidget);
    expect(cover(tester).title, 'Glass River');
    expect(cover(tester).artworkBytes, isNull);
    await close(tester);
  });

  testWidgets('the heart is the new song\'s from the first frame', (tester) async {
    await open(tester);
    await tester.runAsync(
      () => ProviderScope.containerOf(
        tester.element(find.byType(NowPlayingPage)),
      ).read(favouritesRepositoryProvider).addFavourite(ids[1]),
    );
    await _frames(tester, () {});
    expect(find.byTooltip('Add to Favourites'), findsOneWidget);

    await player.skipToNext();
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Remove from Favourites'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove from Favourites'));
    await _frames(tester, () {});
    final favourites = await tester.runAsync(
      () => db.favouriteQueries.watchFavouriteSongIds().first,
    );
    expect(favourites, isEmpty, reason: 'the new song left Favourites; the old one did not go in');
    await close(tester);
  });

  for (final (name, page) in [
    ('lyrics', const NowPlayingPage(startsInLyrics: true)),
    ('chords', const NowPlayingPage(startsInChords: true)),
  ]) {
    testWidgets('with the $name: the same', (tester) async {
      await open(tester, page: page);
      final before = cover(tester);
      await player.skipToNext();
      await _frames(tester, () {
        expect(find.text('Unknown artist'), findsNothing);
        expect(cover(tester), before);
      });
      expect(find.text('Glass River'), findsOneWidget);
      await close(tester);
    });
  }
}

/// Lets the database and the streams go on, and calls [check] after each frame.
Future<void> _frames(WidgetTester tester, VoidCallback check) async {
  for (var frame = 0; frame < 40; frame++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 16));
    check();
  }
}
