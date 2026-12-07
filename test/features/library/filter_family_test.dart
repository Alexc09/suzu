import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/shared/song_lists/filter_words.dart';
import 'package:music_player/data/logic/song_filter.dart';

/// Filter songs › Rating, Mood and Instruments: any pick inside a group, every
/// group across groups, live counts after the user's fixes.
void main() {
  SongFacts facts(
    int songId, {
    Set<SongMood> moods = const {SongMood.happy},
    Set<InstrumentTag> instruments = const {},
  }) => SongFacts(
    songId: songId,
    styles: const {},
    hasVocals: true,
    languageCode: null,
    moods: moods,
    bpm: 100,
    tempo: null,
    energy: 0,
    energyWord: SongEnergy.calm,
    aiTopStyle: null,
    aiLanguageCode: null,
    aiLanguageProbability: null,
    fixedFields: const {},
    instruments: instruments,
  );

  final library = {
    1: facts(1, moods: {SongMood.happy, SongMood.party}, instruments: {InstrumentTag.synth}),
    2: facts(2, instruments: {InstrumentTag.synth, InstrumentTag.drums}),
    3: facts(3, moods: {SongMood.relaxed, SongMood.acoustic}, instruments: {InstrumentTag.piano}),
    4: facts(4, moods: {SongMood.sad}),
  };
  final songs = [
    for (var id = 1; id <= 5; id++) // Song 5 is not analysed.
      LibrarySong(
        id: id,
        mediaStoreId: id,
        title: 'Song $id',
        artist: '',
        album: '',
        relativePath: 'Music/',
        durationMs: 200000,
        dateAddedSec: 1700000000,
      ),
  ];
  const stars = {1: 5, 3: 3, 5: 4};

  List<int> passing(FilterSelection selection) => [
    for (final song in songs)
      if (passesFilter(song, library[song.id], stars[song.id], selection)) song.id,
  ];
  FilterCounts counts(FilterSelection selection) => countFilterChips(
    songs: songs,
    tagsBySongId: library,
    starsBySongId: stars,
    selection: selection,
  );

  test('any mood inside the group, and every group across groups', () {
    final partyOrRelaxed = FilterSelection.none
        .toggleMood(SongMood.party)
        .toggleMood(SongMood.relaxed);
    expect(passing(partyOrRelaxed), [1, 3]);

    final withPiano = partyOrRelaxed.toggleInstrument(InstrumentTag.piano);
    expect(passing(withPiano), [3]);
    expect(withPiano.pickCount, 3);
  });

  test('each chip counts the songs it would add, against the other groups', () {
    final party = counts(FilterSelection.none.toggleMood(SongMood.party));
    expect(party.matchCount, 1);
    // A song counts for each of its moods; the Mood picks are left out.
    expect(party.moodCounts, {
      SongMood.relaxed: 1,
      SongMood.happy: 2,
      SongMood.sad: 1,
      SongMood.aggressive: 0,
      SongMood.party: 1,
      SongMood.acoustic: 1,
    });
    // Instrument counts keep the Mood pick: only song 1 is Party.
    expect(party.instrumentCounts[InstrumentTag.synth], 1);
    expect(party.instrumentCounts[InstrumentTag.drums], 0);
  });

  group('rating', () {
    test('"n stars or more"; unrated songs fail, songs without tags can pass', () {
      expect(passing(FilterSelection.none), [for (final song in songs) song.id]);
      expect(passing(FilterSelection.none.tapStar(3)), [1, 3, 5]);
      expect(passing(FilterSelection.none.tapStar(4)), [1, 5]);
      expect(passing(FilterSelection.none.tapStar(5)), [1]);
      expect(passing(FilterSelection.none.tapStar(3).toggleMood(SongMood.relaxed)), [3]);
    });

    test('the same star again clears it, another one replaces it; it counts as one pick', () {
      final four = FilterSelection.none.tapStar(4);
      expect(four.pickCount, 1);
      expect(four.tapStar(4), FilterSelection.none);
      expect(four.tapStar(2).minStars, 2);
    });

    test('counts per star ignore the picked star and follow the other groups', () {
      expect(counts(FilterSelection.none.tapStar(5)).starCounts, {1: 3, 2: 3, 3: 3, 4: 2, 5: 1});
      final party = counts(FilterSelection.none.toggleMood(SongMood.party));
      expect(party.starCounts, {1: 1, 2: 1, 3: 1, 4: 1, 5: 1});
      final sad = counts(FilterSelection.none.toggleMood(SongMood.sad));
      expect(sad.starCounts[1], 0);
      expect(sad.hasRatedSongs, isTrue, reason: 'some song has stars, though no sad one');
    });

    test('without AI tags only the rating stays', () {
      final both = FilterSelection.none.tapStar(4).toggleMood(SongMood.party);
      expect(both.needsTags, isTrue);
      expect(both.withoutTags, FilterSelection.none.tapStar(4));
      expect(FilterSelection.none.tapStar(4).needsTags, isFalse);
    });

    test('words', () {
      final l10n = AppLocalizationsEn();
      expect(
        [for (var n = 1; n <= 5; n++) starsOrMoreText(l10n, n)],
        ['1 star or more', '2 stars or more', '3 stars or more', '4 stars or more', '5 stars'],
      );
      expect(
        [
          for (final n in [0, 1, 8]) l10n.libraryFilterRatingCount(n),
        ],
        [' · no songs', ' · 1 song', ' · 8 songs'],
      );
    });
  });

  test('picks are values: toggling twice gives the empty filter back', () {
    final once = FilterSelection.none.toggleInstrument(InstrumentTag.violin);
    expect(once, isNot(FilterSelection.none));
    expect(once.toggleInstrument(InstrumentTag.violin), FilterSelection.none);
  });
}
