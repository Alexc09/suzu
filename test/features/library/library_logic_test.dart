import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/features/library/filter_words.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/features/library/song_filter.dart';
import 'package:music_player/data/logic/sort_text.dart' as data;
import 'package:music_player/features/library/song_sort.dart';

LibrarySong song(
  int id, {
  String title = 'Song',
  String artist = '',
  String album = '',
  String folder = 'Music/',
  int durationMs = 200000,
  int dateAddedSec = 1700000000,
  int? year,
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
    SongFacts tags({
      Set<String> styles = const {},
      String? language,
      int? bpm = 100,
    }) => SongFacts(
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
      expect(passesFilter(tags(styles: {'B'}, language: 'ja'), null, selection), isTrue);
      expect(passesFilter(tags(styles: {'B'}, language: 'ko'), null, selection), isFalse);
      expect(passesFilter(null, null, selection), isFalse);
    });

    test('chip counts leave out their own group', () {
      final all = {
        1: tags(styles: {'A'}, language: 'ja'),
        2: tags(styles: {'B'}, language: 'ko'),
      };
      final counts = countFilterChips(
        songIds: all.keys,
        tagsBySongId: all,
        starsBySongId: const {},
        selection: const FilterSelection().toggleStyle('A'),
      );
      expect(counts.matchCount, 1);
      expect(counts.styleCounts, {'A': 1, 'B': 1});
      expect(counts.languageCounts, {'ja': 1});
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

  test('the library sort and smart playlists share one text sort', () {
    expect(identical(sortText, data.sortText), isTrue);
    expect(identical(compareSortText, data.compareSortText), isTrue);
  });
}
