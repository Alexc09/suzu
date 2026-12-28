import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/repositories/song_notes_repository.dart';

import 'test_kit.dart';

void main() {
  final written = DateTime(2026, 11, 28, 23, 10);
  late AppDatabase db;
  late FixedClock clock;
  late SongNotesRepository notes;
  setUp(() {
    db = inMemoryDatabase();
    clock = FixedClock(written);
    notes = SongNotesRepository(db, clock.asClock);
  });
  tearDown(() => db.close());

  test('a change keeps the date; Undo of a change and of a delete put the note back', () async {
    final id = (await seedSongs(db, [scannedSong(1)])).single;
    expect(await notes.save(id, '  By the sea. '), isNull);
    final first = await notes.watchNote(id).first;
    expect((first!.words, first.writtenAt), ('By the sea.', written));

    clock.now = DateTime(2026, 12, 6);
    expect(await notes.save(id, 'In the hills.'), first);
    final changed = await notes.watchNote(id).first;
    expect((changed!.words, changed.writtenAt), ('In the hills.', written));
    await notes.putBack(first);
    expect(await notes.watchNote(id).first, first);

    expect(await notes.delete(id), first);
    expect(await notes.watchNote(id).first, isNull);
    await notes.putBack(first);
    expect(await notes.watchNote(id).first, first);
  });

  test('empty and too long notes are refused; an emoji is one character', () async {
    final id = (await seedSongs(db, [scannedSong(1)])).single;
    expect(() => notes.save(id, ' \n '), throwsArgumentError);
    expect(() => notes.save(id, 'a' * (maxNoteLength + 1)), throwsArgumentError);
    await notes.save(id, '👩‍👩‍👧' * maxNoteLength);
    expect((await notes.watchNote(id).first)!.words, '👩‍👩‍👧' * maxNoteLength);
  });

  test('all notes: newest first, ties by song id, without songs whose file is gone', () async {
    final ids = await seedSongs(db, [for (var i = 1; i <= 4; i++) scannedSong(i)]);
    for (final id in ids) {
      clock.now = id == ids[0] ? DateTime(2026, 12) : written;
      await notes.save(id, 'Note $id');
    }
    Future<void> setMissing(bool isMissing) => (db.update(
      db.songs,
    )..where((s) => s.id.equals(ids[3]))).write(SongsCompanion(isMissing: Value(isMissing)));
    Future<List<int>> shown() async => [for (final n in await notes.watchNotes().first) n.song.id];
    await setMissing(true);
    expect(await shown(), [ids[0], ids[2], ids[1]]);
    await setMissing(false);
    expect(await shown(), [ids[0], ids[3], ids[2], ids[1]]);
  });

  test('a note stays with its song when the file moves and gets another MediaStore id', () async {
    final library = LibraryRepository(db, clock.asClock);
    await library.applyScan([scannedSong(1, fileName: 'a.mp3', title: 'Made up')]);
    final id = (await db.songQueries.allSongs()).single.id;
    await notes.save(id, 'By the sea.');
    await library.applyScan([
      scannedSong(77, fileName: 'a.mp3', title: 'Made up', relativePath: 'Music/Other/'),
    ]);
    final shown = (await notes.watchNotes().first).single;
    expect((shown.note.words, shown.song.mediaStoreId), ('By the sea.', 77));
  });
}
