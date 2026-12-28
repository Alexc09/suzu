import 'package:drift/drift.dart';

import '../database/app_database.dart';

/// A note with the song it is on.
typedef NoteOnSong = ({SongNote note, Song song});

/// Reads and writes of `song_notes`.
extension SongNoteQueries on AppDatabase {
  Stream<SongNote?> watchSongNote(int songId) => _noteOf(songId).watchSingleOrNull();

  Future<SongNote?> songNoteOf(int songId) => _noteOf(songId).getSingleOrNull();

  SimpleSelectStatement<$SongNotesTable, SongNote> _noteOf(int songId) =>
      select(songNotes)..where((note) => note.songId.equals(songId));

  /// Every note, the last written first (ties by song id). A note on a song whose file is gone is
  /// left out but kept, as a favourite is, so it comes back with the song.
  Stream<List<NoteOnSong>> watchSongNotes() {
    final query = select(songNotes).join([innerJoin(songs, songs.id.equalsExp(songNotes.songId))])
      ..where(songs.isMissing.equals(false))
      ..orderBy([OrderingTerm.desc(songNotes.writtenAt), OrderingTerm.desc(songNotes.songId)]);
    return query.watch().map(
      (rows) => [
        for (final row in rows) (note: row.readTable(songNotes), song: row.readTable(songs)),
      ],
    );
  }

  /// A new note is written at [now]; a note the song has already gets [words] and keeps its date.
  Future<void> saveSongNote(int songId, String words, DateTime now) => into(songNotes).insert(
    SongNotesCompanion.insert(songId: Value(songId), words: words, writtenAt: now),
    onConflict: DoUpdate((_) => SongNotesCompanion(words: Value(words))),
  );

  Future<void> deleteSongNote(int songId) =>
      (delete(songNotes)..where((note) => note.songId.equals(songId))).go();

  /// [note] exactly as it was, whatever the song has now.
  Future<void> putSongNote(SongNote note) => into(songNotes).insertOnConflictUpdate(note);
}
