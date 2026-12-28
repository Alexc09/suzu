import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/sheet_message.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/database/app_database.dart' show Song, SongNote;
import '../../data/song_note_providers.dart';
import 'song_note_sheet.dart';

/// Opens "Add a note" for [song], or "Change note" when it has [note], and saves the answer. Its
/// message comes where [context] is, also when that has gone by then: the note on Now playing goes
/// when the next song starts.
Future<void> openSongNote(BuildContext context, {required Song song, SongNote? note}) async {
  final notes = _notesOf(context);
  final place = messagePlaceOf(context);
  final l10n = AppLocalizations.of(context);
  final answer = await showAppBottomSheet<SongNoteAnswer>(
    context: context,
    builder: (_) => SongNoteSheet(
      songLine: l10n.nowPlayingSongInfoSubtitle(
        song.title,
        shownArtist(song.artist, l10n.unknownArtist),
      ),
      words: note?.words,
      writtenAt: note?.writtenAt,
    ),
  );
  switch (answer) {
    case SaveSongNote(:final words):
      await _save(notes, place, song.id, words);
    case DeleteSongNote():
      await _delete(notes, place, song.id);
    case null:
      return;
  }
}

/// Deletes the note on the song, with Undo.
Future<void> deleteSongNote(BuildContext context, int songId) =>
    _delete(_notesOf(context), messagePlaceOf(context), songId);

/// Not a widget's own ref: Undo comes when the widget can be gone.
SongNotesRepository _notesOf(BuildContext context) =>
    ProviderScope.containerOf(context, listen: false).read(songNotesRepositoryProvider);

Future<void> _save(SongNotesRepository notes, MessagePlace place, int songId, String words) async {
  final saved = await saveOrTellAt(place, () async => (before: await notes.save(songId, words)));
  if (saved == null) return;
  final before = saved.before;
  // A new note has no Undo: nothing is lost by it, and it can be deleted.
  _tell(
    place,
    (l10n) => before == null ? l10n.songNoteSaved : l10n.songNoteChanged,
    onUndo: before == null ? null : () => notes.putBack(before),
  );
}

Future<void> _delete(SongNotesRepository notes, MessagePlace place, int songId) async {
  final deleted = await saveOrTellAt(place, () async => (before: await notes.delete(songId)));
  final before = deleted?.before;
  if (before == null) return;
  _tell(place, (l10n) => l10n.songNoteDeleted, onUndo: () => notes.putBack(before));
}

void _tell(
  MessagePlace place,
  String Function(AppLocalizations l10n) message, {
  UndoAction? onUndo,
}) {
  final l10n = place.l10n;
  if (l10n != null) place.show(message: message(l10n), onUndo: onUndo);
}
