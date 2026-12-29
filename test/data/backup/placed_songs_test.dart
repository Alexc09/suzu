import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_analysis.dart';
import 'package:music_player/data/backup/backup_chords.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_song_matcher.dart';
import 'package:music_player/data/backup/placed_songs.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/platform/song_restore_service.dart';

import 'backup_test_kit.dart' show fullResult;

const _phone = '/storage/emulated/0/';
const _card = '/storage/1A2B-3C4D/';

BackupSongKey _key(String path, {String? title}) {
  final place = songPlaceOf(path)!;
  return BackupSongKey(
    path: path,
    relativePath: place.relativePath,
    fileName: place.fileName,
    title: title ?? path,
    artist: 'Artist',
    album: 'Album',
    durationMs: 1000,
  );
}

MatchableSong _song(int id, String path, {String? title}) {
  final place = songPlaceOf(path)!;
  return MatchableSong(
    id: id,
    path: path,
    relativePath: place.relativePath,
    fileName: place.fileName,
    title: title ?? 'song $id',
    artist: 'Artist',
    durationMs: 1000,
  );
}

PlacedSong _placed(String path, String pathHere) =>
    PlacedSong(path: path, pathHere: pathHere, isNew: true);

LeftOutSong _leftOut(String path, {String? inTheWay}) =>
    LeftOutSong(path: path, reason: SongLeftOutReason.inTheWay, fileInTheWay: inTheWay);

BackupDocument _backup(List<BackupSongKey> songs, {List<SmartRule> rules = const []}) =>
    BackupDocument(
      createdAt: DateTime.utc(2026),
      songs: songs,
      smartPlaylists: [
        BackupSmartPlaylist(
          name: 'Smart',
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
          rules: rules,
        ),
      ],
    );

/// Which song each of [keys] becomes on a phone with [songs].
List<int?> _found(List<BackupSongKey> keys, List<MatchableSong> songs) =>
    matchBackupSongs(keys, songs, durationToleranceSeconds: 2, isPresentFirst: true).songIds;

void main() {
  test('a path is split at its storage', () {
    expect(songPlaceOf('${_phone}Music/Pop/a.mp3'), (
      relativePath: 'Music/Pop/',
      fileName: 'a.mp3',
    ));
    expect(songPlaceOf('${_card}Songs/a.mp3'), (relativePath: 'Songs/', fileName: 'a.mp3'));
    expect(songPlaceOf('${_phone}a.mp3'), (relativePath: '', fileName: 'a.mp3'));
    expect(songPlaceOf('/data/a.mp3'), isNull);
  });

  test('songs, AI results and chords get the new folder and file name', () {
    final before = _key('${_card}Songs/a?.mp3');
    final result = withPlacedSongs(
      BackupDocument(
        createdAt: DateTime.utc(2026),
        songs: [before],
        analysis: BackupAnalysis([BackupSongAnalysis(song: before, result: fullResult(1))]),
        chords: BackupChords([BackupSongChords(song: before, results: const [])]),
      ),
      [_placed(before.path, '${_phone}Music/Songs/a_.mp3')],
    );
    final here = _key('${_phone}Music/Songs/a_.mp3', title: before.title);
    expect(result.songs, [here]);
    expect(result.analysis!.songs.single.song, here);
    expect(result.analysis!.songs.single.result, fullResult(1));
    expect(result.chords!.songs.single.song, here);
    expect(result.playlists, isNull);
    expect(result.smartPlaylists, isNull);
  });

  test('two songs of one title that swapped or numbered their places stay apart', () {
    final a = _key('${_phone}Music/x.mp3', title: 'Same');
    final b = _key('${_card}Music/x.mp3', title: 'Same');
    final result = withPlacedSongs(_backup([a, b]), [
      _placed(a.path, '${_phone}Music/x (2).mp3'),
      _placed(b.path, '${_phone}Music/x.mp3'),
    ]);
    expect(
      _found(result.songs, [
        _song(1, '${_phone}Music/x (2).mp3', title: 'Same'),
        _song(2, '${_phone}Music/x.mp3', title: 'Same'),
      ]),
      [1, 2],
    );
  });

  test('the same file twice in the backup is one song here', () {
    final a = _key('${_phone}Music/x.mp3');
    final b = _key('${_card}Music/x.mp3');
    final result = withPlacedSongs(_backup([a, b]), [
      _placed(a.path, a.path),
      _placed(b.path, a.path),
    ]);
    expect(_found(result.songs, [_song(1, a.path)]), [1, 1]);
  });

  group('a song that was left out', () {
    test('keeps its path, and becomes the file in its way or another copy', () {
      final a = _key('${_phone}Music/a.mp3');
      final b = _key('${_phone}Music/b.mp3', title: 'Moved');
      final result = withPlacedSongs(_backup([a, b]), [_leftOut(a.path), _leftOut(b.path)]);
      expect(result.songs, [a, b]);
      expect(
        _found(result.songs, [
          _song(1, a.path),
          _song(2, '${_phone}Music/Old/other.mp3', title: 'Moved'),
        ]),
        [1, 2],
      );
    });

    test('never becomes another song of the backup that has its place now', () {
      final left = _key('${_phone}Music/x.mp3', title: 'Left out');
      final other = _key('${_card}Music/x.mp3', title: 'Other');
      final result = withPlacedSongs(_backup([left, other]), [
        _leftOut(left.path),
        _placed(other.path, left.path),
      ]);
      expect(_found(result.songs, [_song(1, left.path, title: 'Other')]), [null, 1]);
      // Another copy of it is still found by its title.
      expect(
        _found(result.songs, [
          _song(1, left.path, title: 'Other'),
          _song(2, '${_phone}Music/y.mp3', title: 'Left out'),
        ]),
        [2, 1],
      );
    });
  });

  group('a song edited since the backup, with the same folder and name on the card', () {
    const onPhone = '${_phone}Music/x.mp3';
    const onCard = '${_card}Music/x.mp3';

    test('keeps its entries, also when both have one title or its title was edited', () {
      for (final titleNow in ['One', 'Edited']) {
        final placed = withPlacedSongs(
          _backup([_key(onPhone, title: 'One'), _key(onCard, title: 'One')]),
          [
            _leftOut(onPhone, inTheWay: onPhone),
            const PlacedSong(path: onCard, pathHere: onCard, isNew: false),
          ],
        );

        expect(
          _found(placed.songs, [
            _song(1, onPhone, title: titleNow),
            _song(2, onCard, title: 'One'),
          ]),
          [1, 2],
          reason: 'title now: $titleNow',
        );
      }
    });

    test('never becomes the song of the card that has its place on a new phone', () {
      final placed = withPlacedSongs(
        _backup([_key(onPhone, title: 'One'), _key(onCard, title: 'Two')]),
        [_leftOut(onPhone, inTheWay: onPhone), _placed(onCard, onPhone)],
      );

      expect(_found(placed.songs, [_song(1, onPhone, title: 'Two')]), [null, 1]);
    });
  });

  test('a song whose file was gone when the backup was made is found as always', () {
    final gone = _key('${_card}Music/x.mp3', title: 'X');
    final here = _key('${_phone}Music/x.mp3', title: 'X');
    final result = withPlacedSongs(_backup([gone, here]), [_placed(here.path, here.path)]);
    expect(_found(result.songs, [_song(1, here.path, title: 'X')]), [1, 1]);
  });

  group('the folder rules of smart playlists', () {
    List<SmartRule> rulesAfter(List<SmartRule> rules, List<RestoredSong> songs) =>
        withPlacedSongs(_backup([], rules: rules), songs).smartPlaylists!.single.rules;
    SmartRule folders(List<String> values, [SmartOp op = SmartOp.isIn]) =>
        SmartRule(field: SmartField.folder, op: op, values: values);

    test('get the new folder too, also when only subfolders hold songs', () {
      final songs = [
        _placed('${_card}Songs/Pop/a.mp3', '${_phone}Music/Songs/Pop/a.mp3'),
        _placed('${_card}Songs/Rock/b.mp3', '${_phone}Music/Songs/Rock/b.mp3'),
        _placed('${_card}Songsheets/c.mp3', '${_phone}Music/Songsheets/c.mp3'),
      ];
      for (final op in [SmartOp.isIn, SmartOp.isNotIn]) {
        expect(
          rulesAfter([
            folders(['Songs'], op),
          ], songs),
          [
            folders(['Songs', 'Music/Songs/'], op),
          ],
        );
      }
      expect(
        rulesAfter([
          folders(['Songs/Pop/']),
        ], songs),
        [
          folders(['Songs/Pop/', 'Music/Songs/Pop/']),
        ],
      );
    });

    test(
      'get the new folder of card songs from Android 7 to 9, whose rules hold the whole path',
      () {
        const old = '${_card}Music/Pop/a.mp3';
        final placed = withPlacedSongs(
          _backup(
            [
              const BackupSongKey(
                path: old,
                relativePath: '${_card}Music/Pop/',
                fileName: 'a.mp3',
                title: 'a',
                artist: 'Artist',
                album: 'Album',
                durationMs: 1000,
              ),
            ],
            rules: const [
              SmartRule(field: SmartField.folder, op: SmartOp.isIn, values: ['${_card}Music/Pop/']),
            ],
          ),
          [_placed(old, '${_phone}Music/Pop/a.mp3')],
        );

        expect(placed.smartPlaylists!.single.rules.single.values, contains('Music/Pop/'));
      },
    );

    test('never get all of Music for a song that is deeper in it', () {
      expect(
        rulesAfter(
          [
            folders(['Old/']),
          ],
          [_placed('${_phone}Old/Pop/a.mp3', '${_phone}Music/Pop/a.mp3')],
        ),
        [
          folders(['Old/', 'Music/Pop/']),
        ],
      );
    });

    test('stay as they are when their songs kept their folder, and so do other rules', () {
      final rules = [
        folders(['Music/Pop/']),
        const SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Songs/']),
      ];
      expect(
        rulesAfter(rules, [
          _placed('${_card}Music/Pop/a.mp3', '${_phone}Music/Pop/a.mp3'),
          _placed('${_card}Songs/a.mp3', '${_phone}Music/Songs/a.mp3'),
        ]),
        rules,
      );
    });
  });

  test('a song that was never in the backup does not become the song that has its place now', () {
    const unread = '${_phone}Music/x.mp3';
    const cardSong = '${_card}Music/x.mp3';
    final keys = [_key(unread, title: 'Unread'), _key(cardSong, title: 'Card song')];
    LeftOutSong never({String? file}) =>
        LeftOutSong(path: unread, reason: SongLeftOutReason.neverInBackup, fileInTheWay: file);
    final onNewPhone = withPlacedSongs(_backup(keys), [_placed(cardSong, unread), never()]).songs;
    expect(_found(onNewPhone, [_song(7, unread, title: 'Card song')]), [null, 7]);

    // On the same phone both are where they were.
    final onSamePhone = withPlacedSongs(_backup(keys), [
      _placed(cardSong, cardSong),
      never(file: unread),
    ]).songs;
    expect(_found(onSamePhone, [_song(1, unread), _song(2, cardSong)]), [1, 2]);
  });
}
