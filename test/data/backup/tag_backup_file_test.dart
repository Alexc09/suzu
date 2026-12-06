import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/tag_backup_file.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/tag_edit/song_tag_row.dart';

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
