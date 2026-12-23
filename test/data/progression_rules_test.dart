import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/logic/smart_rule_matching.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/data/logic/song_filter.dart';

/// Finding songs by chord progression: the Library filter and the smart playlist rule. Songs 1 to 3
/// have chords, song 4 has none; no song is analysed.
void main() {
  LibrarySong song(int id) => LibrarySong(
    id: id,
    mediaStoreId: 100 + id,
    title: 'Song $id',
    artist: 'Artist',
    album: 'Album',
    relativePath: 'Music/',
    durationMs: 200000,
    dateAddedSec: 1700000000,
  );
  const names = {
    1: {'axis', 'royalRoad'},
    2: {'turnaround'},
    3: <String>{},
  };
  final songs = [for (var id = 1; id <= 4; id++) song(id)];
  final library = SmartLibrary(
    songs: songs,
    labels: SmartLibrary.empty.labels,
    factsBySongId: const {},
    starsBySongId: const {2: 5},
    progressions: const LibraryProgressions(namesBySongId: names),
  );
  SmartRule rule(SmartOp op, List<String> values) =>
      SmartRule(field: SmartField.progression, op: op, values: values);

  group('smart playlist rule', () {
    test('"is" is any of the names; "is not" only takes songs that have chords', () {
      List<int> match(SmartRule rule) => songIdsMatchingSmartRule(rule, library);
      expect(match(rule(SmartOp.isAny, ['axis'])), [1]);
      expect(match(rule(SmartOp.isAny, ['royalRoad', 'turnaround'])), [1, 2]);
      expect(match(rule(SmartOp.isNot, ['axis'])), [2, 3]);
    });

    test('a deleted own progression matches no song, also with "is not"', () {
      List<int> match(SmartRule rule, {Set<String> ownIds = const {}}) => songIdsMatchingSmartRule(
        rule,
        library.withProgressions(LibraryProgressions(namesBySongId: names, ownIds: ownIds)),
      );
      expect(match(rule(SmartOp.isAny, ['own-1'])), isEmpty);
      expect(match(rule(SmartOp.isNot, ['own-1'])), isEmpty);
      expect(match(rule(SmartOp.isNot, ['own-1']), ownIds: {'own-1'}), [1, 2, 3]);
      // The rest of the rule still counts.
      expect(match(rule(SmartOp.isAny, ['own-1', 'axis'])), [1]);
      expect(match(rule(SmartOp.isNot, ['own-1', 'axis'])), [2, 3]);
    });

    test('songs with their names from before match, but not "is not" one that is new', () {
      List<int> match(SmartOp op, String id) => songIdsMatchingSmartRule(
        rule(op, [id]),
        library.withProgressions(
          const LibraryProgressions(
            namesBySongId: names,
            waitingSongIds: {1, 2, 5},
            ownIds: {'own-1'},
          ),
        ),
      );
      expect(match(SmartOp.isAny, 'axis'), [1]);
      expect(match(SmartOp.isNot, 'axis'), [2, 3]);
      expect(match(SmartOp.isAny, 'own-1'), isEmpty);
      expect(match(SmartOp.isNot, 'own-1'), [3], reason: 'only song 3 is worked out with it');
    });

    test('the sheet lists the names songs have, with counts, and a picked one without songs', () {
      expect(smartValueCounts(SmartField.progression, library), hasLength(3));
      expect(
        smartValueCounts(SmartField.progression, library, picked: ['axis', 'canon']),
        containsAll(const [SmartValueCount('axis', 1), SmartValueCount('canon', 0)]),
      );
    });

    test('a name this app does not know stays in the rule and matches no song', () {
      final rules = [
        rule(SmartOp.isAny, ['fromANewerApp', 'turnaround']),
      ];
      final read = smartRulesFromJsonText(smartRulesToJsonText(rules));
      expect(read, rules);
      expect(songIdsMatchingSmartRules(read, library), [2]);
      expect(songIdsMatchingSmartRule(rule(SmartOp.isAny, ['fromANewerApp']), library), isEmpty);
    });
  });

  group('filter', () {
    FilterCounts count(FilterSelection selection) => countFilterChips(
      songs: songs,
      tagsBySongId: const {},
      starsBySongId: library.starsBySongId,
      progressions: library.progressions,
      selection: selection,
    );

    test('any picked progression matches, together with the other groups, without AI tags', () {
      final either = FilterSelection.none.toggleProgression('axis').toggleProgression('turnaround');
      expect(either.needsTags, isFalse);
      expect(either.toggleStyle('A').withoutTags, either);
      expect(either.pickCount, 2);
      List<int> passing(FilterSelection selection) => [
        for (final song in songs)
          if (passesFilter(
            song,
            null,
            library.starsBySongId[song.id],
            selection,
            progressions: names[song.id],
          ))
            song.id,
      ];
      expect(passing(either), [1, 2]);
      expect(passing(either.tapStar(4)), [2]);
      expect(passing(either.toggleProgression('turnaround')), [1]);
    });

    test('counts follow the other groups, not the picks of their own; every name stays', () {
      final counts = count(FilterSelection.none.toggleProgression('axis').tapStar(5));
      expect(counts.matchCount, 0);
      expect(counts.songsWithChordsCount, 3);
      expect(counts.progressionCounts, {'axis': 0, 'royalRoad': 0, 'turnaround': 1});
      expect(counts.starCounts[5], 0);
    });
  });
}
