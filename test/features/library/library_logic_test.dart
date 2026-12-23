import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/shared/song_lists/filter_words.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/data/logic/song_filter.dart';
import 'package:music_player/data/logic/song_sort.dart';

LibrarySong song(
  int id, {
  String title = 'Song',
  String artist = '',
  String album = '',
  String folder = 'Music/',
  int durationMs = 200000,
  int dateAddedSec = 1700000000,
  int? year,
  int? trackNumber,
}) => LibrarySong(
  id: id,
  mediaStoreId: id,
  title: title,
  artist: artist,
  album: album,
  relativePath: folder,
  durationMs: durationMs,
  dateAddedSec: dateAddedSec,
  year: year,
  trackNumber: trackNumber,
);

List<int> ids(List<SongListEntry> entries) => [
  for (final e in entries)
    if (e is SongEntry) e.song.id,
];

void main() {
  group('sortSongs', () {
    test('title sort ignores leading quotes and accents, numbers in number order', () {
      final songs = [
        song(1, title: 'Track 10'),
        song(2, title: "'Ave Maria'"),
        song(3, title: 'Track 2'),
        song(4, title: 'Éclair'),
      ];
      expect(ids(sortSongs(songs, const SongSortChoice.initial())), [2, 4, 3, 1]);
    });

    test('songs with no artist go last in both directions, with an Unknown artist header', () {
      final songs = [song(1, title: 'A'), song(2, artist: 'Zed'), song(3, artist: 'Abba')];
      final asc = sortSongs(
        songs,
        const SongSortChoice(SongSortKey.artist, SortDirection.ascending),
      );
      final desc = sortSongs(
        songs,
        const SongSortChoice(SongSortKey.artist, SortDirection.descending),
      );
      expect(ids(asc), [3, 2, 1]);
      expect(ids(desc), [2, 3, 1]);
      expect(asc.whereType<HeaderEntry>().last.header, const UnknownArtistHeader());
    });

    test('ties sort by title then id, and indexInSongs skips headers', () {
      final songs = [
        song(5, title: 'B', year: 2020),
        song(4, title: 'B', year: 2020),
        song(3, title: 'A', year: 2020),
      ];
      final entries = sortSongs(
        songs,
        const SongSortChoice(SongSortKey.year, SortDirection.descending),
      );
      expect(ids(entries), [3, 4, 5]);
      expect(entries.first, isA<HeaderEntry>());
      expect((entries[1] as SongEntry).indexInSongs, 0);
    });

    test('names that differ only in case, accents or signs each have one header', () {
      const spellings = {
        SongSortKey.artist: ['ABBA', 'Abba', '(Abba'],
        SongSortKey.album: ['Déjà Vu', 'Deja Vu', 'deja vu'],
      };
      for (final MapEntry(key: key, value: names) in spellings.entries) {
        for (final direction in SortDirection.values) {
          final entries = sortSongs([
            for (var i = 0; i < 12; i++)
              song(
                i,
                title: 'Song ${String.fromCharCode(65 + i)}',
                artist: key == SongSortKey.artist ? names[i % 3] : 'Someone',
                album: key == SongSortKey.album ? names[i % 3] : 'Something',
              ),
            song(12, title: 'Last', artist: '', album: ''),
          ], SongSortChoice(key, direction));
          final headers = [for (final entry in entries.whereType<HeaderEntry>()) entry.header];
          expect(headers, hasLength(4), reason: '$key $direction');
          expect(headers.toSet(), hasLength(4));
          // Under each header the titles still go up.
          expect(ids(entries).last, 12);
          expect(ids(entries)[0] < ids(entries)[1], isTrue);
        }
      }
    });

    test('a playlist by artist has no headers, so spellings stay mixed by title', () {
      final entries = sortSongs(
        [
          song(1, title: 'A', artist: 'Abba'),
          song(2, title: 'B', artist: 'ABBA'),
          song(3, title: 'C', artist: 'Abba'),
        ],
        const SongSortChoice(SongSortKey.artist, SortDirection.ascending),
        headers: SongGroupHeaders.datesOnly,
      );
      expect(ids(entries), [1, 2, 3]);
    });

    test('My order keeps the list as it is; a song that is in it twice keeps both places', () {
      final songs = [song(2, title: 'B'), song(1, title: 'A'), song(2, title: 'B')];
      expect(ids(sortSongs(songs, const SongSortChoice.myOrder())), [2, 1, 2]);
      final byTitle = sortSongs(songs, const SongSortChoice.initial());
      expect([for (final e in byTitle) (e as SongEntry).sourceIndex], [1, 0, 2]);
    });

    test('a playlist has headings only for Date added and Release year', () {
      final songs = [song(1, artist: 'X', year: 2020)];
      for (final key in SongSortKey.values) {
        final entries = sortSongs(
          songs,
          SongSortChoice(key, key.defaultDirection),
          headers: SongGroupHeaders.datesOnly,
        );
        expect(
          entries.first is HeaderEntry,
          key == SongSortKey.dateAdded || key == SongSortKey.year,
          reason: key.name,
        );
      }
    });

    test('a saved sort this version does not know counts as none', () {
      expect(
        SongSortChoice.fromSaved('year', isDescending: true),
        const SongSortChoice(SongSortKey.year, SortDirection.descending),
      );
      expect(SongSortChoice.fromSaved('loudness', isDescending: true), isNull);
      expect(SongSortChoice.fromSaved(null, isDescending: null), isNull);
    });

    test('each sort starts in its own direction', () {
      expect(SongSortKey.dateAdded.defaultDirection, SortDirection.descending);
      expect(SongSortKey.length.defaultDirection, SortDirection.ascending);
    });
  });

  group('groups', () {
    test('albums: most songs first, junk and empty albums are one Unknown album, last', () {
      final albums = groupAlbums([
        song(1, album: 'One'),
        song(2, album: 'Two'),
        song(3, album: 'Two'),
        song(4, album: 'AtoZ Downloader'),
        song(5),
      ]);
      expect([for (final a in albums) a.name], ['Two', 'One', '']);
      expect(albums.last.isUnknown, isTrue);
      expect(albums.last.songIds.toSet(), {4, 5});
    });

    // Android gives disc 2 track 3 as 2003, and 3 for a file without a disc tag.
    final discs = [
      song(1, title: 'Amber', album: 'Night Market', trackNumber: 2001),
      song(2, title: 'Birch', album: 'Night Market'),
      song(3, title: 'Cedar', album: 'Night Market', trackNumber: 1010),
      song(4, title: 'Dune', album: 'Night Market', trackNumber: 2),
      song(5, title: 'Aster', album: 'Night Market'),
      song(6, title: 'Ember', album: 'Night Market', trackNumber: 1001),
    ];

    test('an album is in track order, disc by disc, and songs without a number go last', () {
      expect(groupAlbums(discs).single.songIds, [6, 4, 3, 1, 5, 2]);
      for (final direction in SortDirection.values) {
        expect(ids(sortSongs(discs, SongSortChoice(SongSortKey.album, direction))), [
          6, 4, 3, 1, 5, 2, //
        ]);
      }
    });

    test('"Unknown album", artists and folders stay in title order', () {
      final songs = [
        song(1, title: 'Birch', artist: 'Made-up Band', trackNumber: 1),
        song(2, title: 'Amber', artist: 'Made-up Band', trackNumber: 2),
      ];
      expect(groupAlbums(songs).single.songIds, [2, 1]);
      expect(groupArtists(songs).single.songIds, [2, 1]);
      expect(groupFolders(songs).single.songIds, [2, 1]);
    });

    // Review R1-B09: a tag that literally says "Unknown Artist" showed as its own artist,
    // at the top, next to the real "Unknown artist" group at the bottom.
    test('artists: an "Unknown Artist" tag (any case) joins the Unknown artist group, last', () {
      final artists = groupArtists([
        song(1, artist: 'Unknown Artist'),
        song(2, artist: 'unknown artist'),
        song(3, artist: 'Made-up Band'),
        song(4),
        song(5, artist: '<unknown>'),
      ]);
      expect([for (final a in artists) a.name], ['Made-up Band', '']);
      expect(artists.last.songIds.toSet(), {1, 2, 4, 5});
    });

    test(
      'songs by artist: an "Unknown Artist" tag sorts last, under the Unknown artist header',
      () {
        final entries = sortSongs([
          song(1, title: 'A', artist: 'Unknown Artist'),
          song(2, title: 'B', artist: 'Made-up Band'),
          song(3, title: 'C'),
        ], const SongSortChoice(SongSortKey.artist, SortDirection.ascending));
        expect(ids(entries), [2, 1, 3]);
        final headers = [for (final e in entries.whereType<HeaderEntry>()) e.header];
        expect(headers, hasLength(2));
        expect(headers.last, isA<UnknownArtistHeader>());
      },
    );

    test('folders: path below the top folder; songs in the top folder have an empty name', () {
      final folders = groupFolders([song(1, folder: 'Music/K-Pop/'), song(2, folder: 'Music/')]);
      expect([for (final f in folders) f.name], ['', 'K-Pop']);
    });
  });

  group('filter', () {
    SongFacts tags({Set<String> styles = const {}, String? language, int? bpm = 100}) => SongFacts(
      songId: 0,
      styles: styles,
      hasVocals: true,
      languageCode: language,
      moods: const {SongMood.relaxed},
      bpm: bpm,
      tempo: null,
      energy: 0,
      energyWord: SongEnergy.calm,
      aiTopStyle: null,
      aiLanguageCode: language,
      aiLanguageProbability: null,
      fixedFields: const {},
    );

    test('any pick inside a group, every group across groups; untagged songs never pass', () {
      final selection = const FilterSelection()
          .toggleStyle('A')
          .toggleStyle('B')
          .toggleLanguage('ja');
      expect(passesFilter(song(1), tags(styles: {'B'}, language: 'ja'), null, selection), isTrue);
      expect(passesFilter(song(1), tags(styles: {'B'}, language: 'ko'), null, selection), isFalse);
      expect(passesFilter(song(1), null, null, selection), isFalse);
    });

    test('chip counts leave out their own group', () {
      final all = {
        1: tags(styles: {'A'}, language: 'ja'),
        2: tags(styles: {'B'}, language: 'ko'),
      };
      final counts = countFilterChips(
        songs: [song(1), song(2)],
        tagsBySongId: all,
        starsBySongId: const {},
        selection: const FilterSelection().toggleStyle('A'),
      );
      expect(counts.matchCount, 1);
      expect(counts.styleCounts, {'A': 1, 'B': 1});
      expect(counts.languageCounts, {'ja': 1});
    });

    int addedIn(int year) => DateTime(year, 6).millisecondsSinceEpoch ~/ 1000;

    test('Name finds titles and artists, without case and accents', () {
      final selection = const FilterSelection(name: ' ECLAIR ');
      expect(passesFilter(song(1, title: 'Éclair de lune'), null, null, selection), isTrue);
      expect(passesFilter(song(1, artist: 'The Eclairs'), null, null, selection), isTrue);
      expect(passesFilter(song(1, title: 'Glass River'), null, null, selection), isFalse);
      expect(const FilterSelection(name: '  ').isEmpty, isTrue);
    });

    test('Date added: one choice a year, and more than 6 years share the last one', () {
      List<AddedYear> choices(List<int> years) =>
          addedYearChoices([for (final y in years) song(y, dateAddedSec: addedIn(y))]);
      expect(choices([2019, 2021, 2020, 2021, 2016, 2017, 2018]), const [
        AddedYear(2021),
        AddedYear(2020),
        AddedYear(2019),
        AddedYear(2018),
        AddedYear(2017),
        AddedYear(2016),
      ]);
      expect(choices([2019, 2021, 2020, 2016, 2017, 2018, 2012]), const [
        AddedYear(2021),
        AddedYear(2020),
        AddedYear(2019),
        AddedYear(2018),
        AddedYear(2017),
        AddedYear(2016, andOlder: true),
      ]);
    });

    test('Name, Date added and Rating need no tags; the counts follow the name', () {
      final songs = [
        song(1, title: 'Paper', dateAddedSec: addedIn(2021)),
        song(2, title: 'Paper Boat', dateAddedSec: addedIn(2020)),
        song(3, title: 'Glass', dateAddedSec: addedIn(2020)),
      ];
      final selection = const FilterSelection(
        name: 'paper',
      ).toggleAddedYear(const AddedYear(2020)).toggleStyle('A');
      expect(selection.pickCount, 3);
      final counts = countFilterChips(
        songs: songs,
        tagsBySongId: const {},
        starsBySongId: const {3: 4},
        selection: selection.withoutTags,
      );
      expect(counts.matchCount, 1);
      expect(counts.addedCounts, {const AddedYear(2021): 1, const AddedYear(2020): 1});
      expect(counts.starCounts[1], 0);
      expect(counts.hasRatedSongs, isTrue);
    });

    test('tempo bounds are the lowest and highest BPM', () {
      expect(
        bpmBoundsOf([tags(bpm: 70), tags(bpm: 185), tags(bpm: null)]),
        const BpmRange(70, 185),
      );
    });

    test('tempo presets use the tuned song-info tempo cut-offs', () {
      const bounds = BpmRange(70, 185);
      List<BpmRange> ranges(SongTagTuning tuning) => [
        for (final preset in tempoPresets(bounds, tuning)) preset.range,
      ];

      expect(ranges(const SongTagTuning()), const [
        BpmRange(70, 89),
        BpmRange(90, 129),
        BpmRange(130, 185),
      ]);
      expect(ranges(const SongTagTuning(tempoMediumFromBpm: 100, tempoFastFromBpm: 160)), const [
        BpmRange(70, 99),
        BpmRange(100, 159),
        BpmRange(160, 185),
      ]);
    });
  });
}
