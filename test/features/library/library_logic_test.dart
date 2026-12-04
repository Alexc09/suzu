import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/library_song.dart';
import 'package:music_player/features/library/song_filter.dart';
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
    test(
      'title sort ignores leading quotes and accents, numbers in number order',
      () {
        final songs = [
          song(1, title: 'Track 10'),
          song(2, title: "'Ave Maria'"),
          song(3, title: 'Track 2'),
          song(4, title: 'Éclair'),
        ];
        expect(ids(sortSongs(songs, const SongSortChoice.initial())), [
          2,
          4,
          3,
          1,
        ]);
      },
    );

    test(
      'songs with no artist go last in both directions, with an Unknown artist header',
      () {
        final songs = [
          song(1, title: 'A'),
          song(2, artist: 'Zed'),
          song(3, artist: 'Abba'),
        ];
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
        expect(
          asc.whereType<HeaderEntry>().last.header,
          const UnknownArtistHeader(),
        );
      },
    );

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
    test(
      'albums: most songs first, junk and empty albums are one Unknown album, last',
      () {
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
      },
    );

    test(
      'folders: path below the top folder; songs in the top folder have an empty name',
      () {
        final folders = groupFolders([
          song(1, folder: 'Music/K-Pop/'),
          song(2, folder: 'Music/'),
        ]);
        expect([for (final f in folders) f.name], ['', 'K-Pop']);
      },
    );
  });

  group('filter', () {
    const sound = SongSoundTags(
      songId: 0,
      bpm: 100,
      moodHappy: 0.1,
      moodSad: 0.1,
      moodRelaxed: 0.9,
      moodAggressive: 0,
    );
    FilterTags tags({
      Set<String> styles = const {},
      String? language,
      int? bpm = 100,
      SongMood mood = SongMood.relaxed,
    }) => FilterTags(
      styles: styles,
      languageCode: language,
      voice: SongVoice.vocals,
      mood: mood,
      bpm: bpm,
    );

    test(
      'any pick inside a group, every group across groups; untagged songs never pass',
      () {
        final selection = const FilterSelection()
            .toggleStyle('A')
            .toggleStyle('B')
            .toggleLanguage('ja');
        expect(
          passesFilter(tags(styles: {'B'}, language: 'ja'), selection),
          isTrue,
        );
        expect(
          passesFilter(tags(styles: {'B'}, language: 'ko'), selection),
          isFalse,
        );
        expect(passesFilter(null, selection), isFalse);
      },
    );

    test('chip counts leave out their own group', () {
      final all = {
        1: tags(styles: {'A'}, language: 'ja'),
        2: tags(styles: {'B'}, language: 'ko'),
      };
      final counts = countFilterChips(
        all,
        const FilterSelection().toggleStyle('A'),
      );
      expect(counts.matchCount, 1);
      expect(counts.styleCounts, {'A': 1, 'B': 1});
      expect(counts.languageCounts, {'ja': 1});
    });

    test('voice, mood and tempo fixes win over the AI, latest first', () {
      const labels = LibraryLabels(
        stylesBySongId: {1: {}},
        languageBySongId: {},
        styleCounts: [],
        languageCounts: [],
      );
      final built = buildFilterTags(
        labels: labels,
        guessBySongId: {1: const FilterGuess(hasVocals: true, sound: sound)},
        fixes: const [
          UserLabelFix(
            songId: 1,
            field: LabelField.vocals,
            action: LabelFixAction.set,
            value: VocalsValue.instrumental,
          ),
          UserLabelFix(
            songId: 1,
            field: LabelField.mood,
            action: LabelFixAction.set,
            value: 'happy',
          ),
          UserLabelFix(
            songId: 1,
            field: LabelField.bpm,
            action: LabelFixAction.set,
            value: '62',
          ),
        ],
      );
      expect(built[1]!.voice, SongVoice.instrumental);
      expect(built[1]!.mood, SongMood.happy);
      expect(built[1]!.bpm, 62);
    });

    test('tempo bounds are the lowest and highest BPM', () {
      expect(
        bpmBoundsOf([tags(bpm: 70), tags(bpm: 185), tags(bpm: null)]),
        const BpmRange(70, 185),
      );
    });
  });
}
