import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/playing_list_words.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/features/player_bar/playback_session.dart';
import 'package:music_player/features/search/search_block_words.dart';
import 'package:music_player/shared/song_lists/progression_words.dart';

import '../data/chords/library_progressions_kit.dart' show realKnownProgressions;
import '../features/player_bar/player_test_kit.dart';

/// "Playing from" after a change of the app's language.
void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final de = lookupAppLocalizations(const Locale('de'));
  final ja = lookupAppLocalizations(const Locale('ja'));
  final fr = lookupAppLocalizations(const Locale('fr'));
  final List<KnownProgression> progressions = realKnownProgressions;

  String? inWords(AppLocalizations l10n, PlaybackSession session) =>
      playingListNameIn(l10n, session, progressions);

  PlaybackSession session(
    String name,
    ListSource source, {
    String? key,
    int? id,
    bool isWholeLibrary = false,
  }) => PlaybackSession(
    listName: name,
    source: source,
    listKey: key,
    listId: id,
    isWholeLibrary: isWholeLibrary,
  );

  /// The app's own names, each with the list it is for.
  final named = <String, (String Function(AppLocalizations), PlaybackSession Function(String))>{
    'Library': ((l) => l.navLibrary, (n) => session(n, ListSource.library)),
    'Whole library': (
      (l) => l.shuffleScopeWholeLibrary,
      (n) => session(n, ListSource.library, isWholeLibrary: true),
    ),
    'Favourites': ((l) => l.playlistsFavourites, (n) => session(n, ListSource.favourites)),
    'Recently played': ((l) => l.homeRecentlyPlayed, (n) => session(n, ListSource.recentlyPlayed)),
    'Most played': ((l) => l.homeMostPlayed, (n) => session(n, ListSource.mostPlayed)),
    'a mood': ((l) => l.moodName('sad'), (n) => session(n, ListSource.mood, key: 'sad')),
    'an instrument': (
      (l) => l.instrumentTagName('piano'),
      (n) => session(n, ListSource.instrument, key: 'piano'),
    ),
    'a language sung': ((l) => l.languageJa, (n) => session(n, ListSource.language, key: 'ja')),
    'Search': ((l) => l.navSearch, (n) => session(n, ListSource.search)),
    'Memories': ((l) => l.memoriesTitle, (n) => session(n, ListSource.other)),
    'Your notes': ((l) => l.yourNotesTitle, (n) => session(n, ListSource.other)),
    'a search': (
      (l) => l.searchPlayingFrom('blue (live)', const []),
      (n) => session(n, ListSource.search),
    ),
    'a mix': ((l) => l.mixMoodCalm, (n) => session(n, ListSource.mix, id: 3)),
    'a mix with its style': (
      (l) => l.mixMoodWithStyle(l.mixMoodEnergetic, 'K-pop'),
      (n) => session(n, ListSource.mix, id: 3),
    ),
    'a walk': (
      (l) => l.mapWalkPlayingFrom,
      (n) => session(n, ListSource.mapWalk, key: 'polkaTown|Pop'),
    ),
    'songs without an artist': ((l) => l.unknownArtist, (n) => session(n, ListSource.artist)),
    'an opened file': ((l) => l.openedFileListName, (n) => session(n, ListSource.other)),
  };

  for (final MapEntry(key: what, value: (word, listCalled)) in named.entries) {
    test('$what follows the language, from any to any', () {
      expect(word(de), isNot(word(en)), reason: 'or this test proves nothing');
      expect(inWords(de, listCalled(word(en))), word(de));
      expect(inWords(ja, listCalled(word(de))), word(ja) == word(de) ? isNull : word(ja));
      expect(inWords(en, listCalled(word(ja))), word(en));
      expect(inWords(de, listCalled(word(de))), isNull, reason: 'already in German');
    });
  }

  test('names that are not the app\'s stay', () {
    for (final list in [
      session('Favourites', ListSource.playlist, id: 4),
      session('Library', ListSource.album),
      session('Most played', ListSource.smartPlaylist, id: 2),
      session('Made-up Band', ListSource.artist),
      session('Download', ListSource.folder),
      session('Slow evening', ListSource.progression, key: 'own-1'),
      session('Something else', ListSource.other),
      const PlaybackSession(),
    ]) {
      expect(inWords(de, list), isNull, reason: '${list.listName}');
    }
  });

  test('a built-in chord progression follows, by its id', () {
    final id = progressions.first.name;
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final inEnglish = session(
        progressionHeading(en, id, progressions).title,
        ListSource.progression,
        key: id,
      );
      expect(
        inWords(l10n, inEnglish) ?? inEnglish.listName,
        progressionHeading(l10n, id, progressions).title,
      );
    }
  });

  testWidgets('an artist whose tag is "Unknown artist" in another language keeps its name', (
    tester,
  ) async {
    final h = (await tester.runAsync(PlayerHarness.start))!;
    late WidgetRef ref;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: h.container,
        child: Consumer(
          builder: (_, r, _) {
            ref = r;
            return const SizedBox();
          },
        ),
      ),
    );
    for (final (tag, name) in [
      (fr.unknownArtist, fr.unknownArtist),
      ('<unknown>', en.unknownArtist),
    ]) {
      await tester.runAsync(() async {
        await h.db.update(h.db.songs).write(SongsCompanion(artist: Value(tag)));
        await h.controller.playSongs(
          h.songIds.sublist(0, 2),
          listName: fr.unknownArtist,
          source: ListSource.artist,
        );
        await wordPlayingListIn(ref, en);
      });
      expect(h.session.listName, name, reason: tag);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(h.dispose);
  });
}
