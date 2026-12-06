import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/tag_backup_file.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/tag_edit/song_tag_row.dart';
import 'package:music_player/platform/tag_editor_service.dart';

void main() {
  final backup = TagBackup(
    createdAt: DateTime.utc(2026, 12, 6, 8, 30),
    songs: const [
      TagBackupSong(
        mediaStoreId: 7,
        path: '/storage/emulated/0/Music/Test/one.mp3',
        tags: {
          'TITLE': ['One'],
          'ARTIST': ['Alpha', 'Beta'],
        },
      ),
    ],
  );

  test('tags.json: format, version, time and every value of each tag', () {
    expect(tagBackupToJson(backup), {
      'format': 'dev.musicplayer.music_player-tags',
      'version': 1,
      'createdAt': '2026-12-06T08:30:00.000Z',
      'songs': [
        {
          'mediaStoreId': 7,
          'path': '/storage/emulated/0/Music/Test/one.mp3',
          'tags': {
            'TITLE': ['One'],
            'ARTIST': ['Alpha', 'Beta'],
          },
        },
      ],
    });
  });

  test('the zip holds tags.json, which reads back the same', () {
    final zip = ZipDecoder().decodeBytes(encodeTagBackupZip(backup));
    expect([for (final f in zip.files) f.name], ['tags.json']);
    final read = tagBackupFromJson(jsonDecode(utf8.decode(zip.files.single.readBytes()!)));
    expect(read.createdAt, backup.createdAt);
    expect(read.songs.single.tags, backup.songs.single.tags);
    expect(read.songs.single.path, backup.songs.single.path);
  });

  group('covers', () {
    final front = FilePicture(bytes: Uint8List.fromList([1, 2, 3]), mimeType: 'image/jpeg');
    final back = FilePicture(
      bytes: Uint8List.fromList([9, 8]),
      mimeType: 'image/png',
      pictureType: 'Back Cover',
      description: 'made up',
    );
    TagBackupSong song(int id, List<FilePicture> pictures) => TagBackupSong(
      mediaStoreId: id,
      path: '/storage/emulated/0/Music/Test/$id.mp3',
      tags: const {
        'TITLE': ['One'],
      },
      pictures: pictures,
    );
    final withCovers = TagBackup(
      createdAt: DateTime.utc(2026, 12, 6, 8, 30),
      songs: [
        song(1, [front, back]),
        song(2, [front]),
        song(3, const []),
      ],
    );

    test('every picture is saved byte for byte and reads back, equal ones stored once', () {
      final bytes = encodeTagBackupZip(withCovers);
      expect(
        [for (final f in ZipDecoder().decodeBytes(bytes).files) f.name],
        ['covers/1.jpg', 'covers/2.png', 'tags.json'],
      );
      final read = decodeTagBackupZip(bytes);
      expect(read.songs.map((s) => s.pictures), [
        [front, back],
        [front],
        <FilePicture>[],
      ]);
      expect(read.songs.first.pictures.last.pictureType, 'Back Cover');
      expect(read.songs.first.pictures.last.description, 'made up');
    });

    test('a backup without covers (the older format) still loads', () {
      final read = decodeTagBackupZip(encodeTagBackupZip(backup));
      expect(read.songs.single.pictures, isEmpty);
      expect(read.songs.single.tags, backup.songs.single.tags);
    });

    test('a missing picture entry drops that picture, the tags still load', () {
      final json = tagBackupToJson(
        withCovers,
        pictureFileNames: {front: 'covers/1.jpg', back: 'covers/2.png'},
      );
      final read = tagBackupFromJson(
        jsonDecode(jsonEncode(json)),
        readEntry: (name) => name == 'covers/1.jpg' ? front.bytes : null,
      );
      expect(read.songs.first.pictures, [front]);
      expect(read.songs.first.tags, withCovers.songs.first.tags);
    });
  });

  test('a newer version or another file is refused', () {
    final json = tagBackupToJson(backup);
    expect(() => tagBackupFromJson({...json, 'version': 2}), throwsFormatException);
    expect(() => tagBackupFromJson({...json, 'format': 'x'}), throwsFormatException);
    // An unknown key from a later version is ignored.
    expect(tagBackupFromJson({...json, 'later': true}).songs, hasLength(1));
  });

  test('file names: local time, then -2, -3 when taken', () {
    final at = DateTime(2026, 1, 2, 3, 4);
    expect(tagBackupFileName(at), 'tags-2026-01-02-0304.zip');
    expect(
      tagBackupFileName(at, takenNames: {'tags-2026-01-02-0304.zip', 'tags-2026-01-02-0304-2.zip'}),
      'tags-2026-01-02-0304-3.zip',
    );
  });

  test('song row columns from file tags', () {
    final row = songRowFromFileTags({
      'ARTIST': ['Alpha', 'Beta'],
      'DATE': ['2016-05-01'],
      'TRACKNUMBER': ['03/12'],
      'GENRE': ['Rock'],
    }, fileName: 'made up.flac');
    expect(row.title.value, 'made up');
    expect(row.artist.value, 'Alpha, Beta');
    expect(row.album.value, '');
    expect(row.genre.value, 'Rock');
    expect(row.year.value, 2016);
    expect(row.trackNumber.value, 3);
    final empty = songRowFromFileTags(const {
      'TRACKNUMBER': ['0'],
    }, fileName: 'x.mp3');
    expect((empty.genre.value, empty.year.value, empty.trackNumber.value), (null, null, null));
    expect(row, isA<SongsCompanion>());
  });
}
