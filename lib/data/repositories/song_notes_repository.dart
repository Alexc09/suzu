import 'package:flutter/widgets.dart' show StringCharacters;

import '../clock.dart';
import '../database/app_database.dart';
import '../queries/song_note_queries.dart';

export '../queries/song_note_queries.dart' show NoteOnSong;

/// The longest note, in characters as the user sees them (an emoji is one), as a text field with
/// this `maxLength` counts them.
const int maxNoteLength = 140;

/// The user's notes on songs, one per song.
class SongNotesRepository {
  SongNotesRepository(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  /// The note on the song, or null, live.
  Stream<SongNote?> watchNote(int songId) => _db.watchSongNote(songId);

  /// Every note whose song is here, the last written first, live.
  Stream<List<NoteOnSong>> watchNotes() => _db.watchSongNotes();

  /// Saves [words] without the spaces around them. A change keeps the date the note was written.
  /// Returns the note from before (for [putBack]), or null when the song had none.
  Future<SongNote?> save(int songId, String words) {
    final trimmed = words.trim();
    if (trimmed.isEmpty || trimmed.characters.length > maxNoteLength) {
      throw ArgumentError.value(words, 'words', 'must be 1 to $maxNoteLength characters');
    }
    return _db.transaction(() async {
      final before = await _db.songNoteOf(songId);
      await _db.saveSongNote(songId, trimmed, _clock());
      return before;
    });
  }

  /// Deletes the note and returns it (for [putBack]), or null when there was none.
  Future<SongNote?> delete(int songId) => _db.transaction(() async {
    final before = await _db.songNoteOf(songId);
    await _db.deleteSongNote(songId);
    return before;
  });

  /// Undo of [save] and [delete]: the note exactly as it was, with its date.
  Future<void> putBack(SongNote note) => _db.putSongNote(note);
}
