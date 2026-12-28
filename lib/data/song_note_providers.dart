import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/app_database.dart';
import 'providers.dart';
import 'repositories/song_notes_repository.dart';

export 'repositories/song_notes_repository.dart';

final songNotesRepositoryProvider = Provider<SongNotesRepository>(
  (ref) => SongNotesRepository(ref.watch(databaseProvider), ref.watch(clockProvider)),
);

/// The note on a song, or null, live (Song info, Now playing).
final songNoteProvider = StreamProvider.autoDispose.family<SongNote?, int>(
  (ref, songId) => ref.watch(songNotesRepositoryProvider).watchNote(songId),
);

/// Every note whose song is here, the last written first, live ("Your notes").
final songNotesProvider = StreamProvider.autoDispose<List<NoteOnSong>>(
  (ref) => ref.watch(songNotesRepositoryProvider).watchNotes(),
);
