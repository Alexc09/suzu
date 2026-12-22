import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/lyrics_wiring.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/lyrics/lyrics_track.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/search/search_engine.dart';
import 'package:music_player/features/search/search_lyrics_source.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';
import '../features/now_playing/lyrics_test_kit.dart';
import '../features/player_bar/player_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  test('Search gets no lyric lines, not an endless wait, when lyrics fail to load', () async {
    final container = ProviderContainer(
      overrides: [
        lyricsRepositoryProvider.overrideWith(
          (ref) async => throw StateError('made-up load failure'),
        ),
        searchLyricsSourceProvider.overrideWith(RepositorySearchLyrics.new),
      ],
    );
    addTearDown(container.dispose);

    final updates = <List<SearchLyricLine>>[];
    final errors = <Object>[];
    final subscription = container
        .read(searchLyricsSourceProvider)
        .watchLines()
        .listen(updates.add, onError: errors.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    expect(updates, [isEmpty]);
    expect(errors, isEmpty);
  });

  test('Search gets every saved lyrics line, again after each new save', () async {
    final db = inMemoryDatabase();
    final ids = await seedSongs(db, [
      scannedSong(1, title: 'Paper Lanterns', artist: 'Made-Up Artist 1'),
    ]);
    final fakes = LyricsFakes(isOnlineOn: true);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        ...fakes.overrides,
        searchLyricsSourceProvider.overrideWith(RepositorySearchLyrics.new),
      ],
    );
    addTearDown(() async {
      container.dispose();
      fakes.dispose();
      await db.close();
    });

    final updates = <List<SearchLyricLine>>[];
    final subscription = container
        .read(searchLyricsSourceProvider)
        .watchLines()
        .listen(updates.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    expect(updates, [isEmpty]);

    fakes.http.answer(200, lrclibAnswer(synced: madeUpLrc));
    final song = (await db.select(db.songs).get()).single;
    expect(song.id, ids.single);
    final repository = await container.read(lyricsRepositoryProvider.future);
    await repository.findOnline(lyricsTrackOf(song));
    await pumpEventQueue();
    expect(updates, hasLength(2));
    expect(
      [for (final line in updates.last) (line.songId, line.text, line.startMs)],
      [
        (song.id, 'First made-up line', 1000),
        (song.id, 'Second made-up line', 5000),
        (song.id, 'Third line after a gap', 20000),
      ],
    );

    // Another title: the lyrics view has none now, so neither has Search, until Undo.
    final library = container.read(libraryRepositoryProvider);
    await library.updateSongRows({song.id: const SongsCompanion(title: Value('Edited'))});
    await pumpEventQueue();
    expect(updates.last, isEmpty);
    await library.updateSongRows({song.id: SongsCompanion(title: Value(song.title))});
    await pumpEventQueue();
    expect(updates.last, hasLength(3));
    // A change that leaves the lines alone does not make Search load again.
    final updateCount = updates.length;
    await library.updateSongRows({song.id: const SongsCompanion(album: Value('Other'))});
    await pumpEventQueue();
    expect(updates, hasLength(updateCount));
  });

  testWidgets('a Lyrics result plays the song from its line and opens Now playing in lyrics mode', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final fakes = LyricsFakes();
    addTearDown(fakes.dispose);
    final h = (await tester.runAsync(
      () => PlayerHarness.start(songCount: 3, overrides: fakes.overrides),
    ))!;
    addTearDown(() => tester.runAsync(h.dispose));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: MaterialApp(
          navigatorKey: h.container.read(rootNavigatorKeyProvider),
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SizedBox.expand()),
        ),
      ),
    );
    final songId = h.songIds[1];
    final ref = h.container.read(_refProvider);
    // The pushed page stays open, so the call never ends here.
    unawaited(playFromLyricLine(ref, songId, 42000, listName: 'Search'));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(h.queue, [songId]);
    expect(h.player.state.positionMs, 42000);
    expect(h.session.listName, 'Search');
    // A later shuffle says "from your search results", as for a Songs result.
    expect(h.session.source, ListSource.search);
    final page = tester.widget<NowPlayingPage>(find.byType(NowPlayingPage));
    expect(page.startsInLyrics, isTrue);
    expect(find.text('No lyrics for this song'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}

/// Hands the test a [Ref], as the app's wiring gets one.
final _refProvider = Provider<Ref>((ref) => ref);
