import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/shared/notes/song_note_flow.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';

final DateTime noteWritten = DateTime(2026, 11, 28, 23, 10);

/// A made-up song in a real database, and a page with a button that opens the sheet for its note.
class NoteKit {
  NoteKit(this.tester);

  final WidgetTester tester;
  final AppDatabase db = inMemoryDatabase();
  late final Song song;
  final FixedClock clock = FixedClock(noteWritten);
  late final SongNotesRepository notes = SongNotesRepository(db, clock.asClock);

  Future<void> open({
    String? note,
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool opensSheet = true,
  }) async {
    addTearDown(() => tester.runAsync(db.close));
    final before = await tester.runAsync(() async {
      final id = (await seedSongs(db, [
        scannedSong(1, title: 'Paper Lanterns', artist: 'The Example Band'),
      ])).single;
      song = await (db.select(db.songs)..where((s) => s.id.equals(id))).getSingle();
      if (note != null) await notes.save(id, note);
      return (note: await notes.watchNote(id).first);
    });
    clock.now = DateTime(2026, 12, 6);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          songNotesRepositoryProvider.overrideWithValue(notes),
        ],
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => openSongNote(context, song: song, note: before!.note),
              child: const Text('open'),
            ),
          ),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    if (!opensSheet) return;
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  /// Lets the database answer, and sheets and messages come and go.
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 2)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> tap(String button) async {
    await tester.tap(find.text(button));
    await settle();
  }

  Future<SongNote?> saved() async =>
      (await tester.runAsync(() async => (note: await notes.watchNote(song.id).first)))!.note;
}
