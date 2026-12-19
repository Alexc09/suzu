import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/opened_files.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/platform/models.dart';

import '../data/test_kit.dart';

void main() {
  test('only a request for a file opened from another app names one', () {
    expect(openedFileIdOf('file:-3'), -3);
    expect(openedFileIdOf('file:3'), isNull, reason: 'a library song is never asked for this way');
    expect(openedFileIdOf('file:x'), isNull);
    expect(openedFileIdOf('now_playing'), isNull);
    expect(openedFileIdOf(null), isNull);
  });

  test('a file with no title in its tags shows its name without the ending', () {
    String titleOf(String fileName, [String title = '']) =>
        OpenedFile(songId: -1, fileName: fileName, title: title).shownTitle;
    expect(titleOf('My song.v2.mp3'), 'My song.v2');
    expect(titleOf('.mp3'), '.mp3');
    expect(titleOf('a.mp3', 'Paper Lanterns'), 'Paper Lanterns');
  });

  test('the library song that a file is: by MediaStore id, else by name and size', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final ids = await seedSongs(db, [scannedSong(11), scannedSong(12)]);
    final library = LibraryRepository(db, DateTime.now);
    final song = (await library.songsByIds([ids.first])).single;
    Future<int?> idOf({int? mediaStoreId, String? name, int? size}) async =>
        (await library.presentSongOfFile(
          OpenedFile(
            songId: -1,
            mediaStoreId: mediaStoreId,
            fileName: name ?? song.fileName,
            sizeBytes: size ?? song.sizeBytes,
          ),
        ))?.id;

    expect(song.sizeBytes, greaterThan(0));
    expect(await idOf(), song.id);
    expect(await idOf(mediaStoreId: 12, name: 'x.mp3'), ids.last);
    expect(await idOf(size: song.sizeBytes + 1), isNull);
    expect(await idOf(size: 0), isNull, reason: 'the size is not known');
    await library.setSongsMissing([song.id], isMissing: true);
    expect(await idOf(), isNull, reason: 'deleted from the phone');
  });

  test('an opened file has a row like a song, but only while it is open', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final library = LibraryRepository(
      db,
      DateTime.now,
      openedFileSong: (id) async =>
          id == -1 ? songOfOpenedFile(const OpenedFile(songId: -1, title: 'Note')) : null,
    );
    expect((await library.songsByIds([-1, -2])).map((song) => song.title), ['Note']);
    expect(await library.watchPresentSongs().first, isEmpty, reason: 'never in the library');
  });
}
