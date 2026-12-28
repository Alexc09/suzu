import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_codec.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/queries/backup_queries.dart';
import 'package:music_player/data/queries/song_note_queries.dart';

import '../test_kit.dart';
import 'backup_test_kit.dart';

/// Notes on songs in backups: the `notes` key, restore and its Undo.
void main() {
  final written = DateTime(2026, 11, 28, 23, 10);
  late BackupPhone oldPhone;
  late BackupPhone newPhone;
  setUp(() {
    oldPhone = BackupPhone();
    newPhone = BackupPhone();
  });
  tearDown(() async {
    await oldPhone.close();
    await newPhone.close();
  });

  /// Songs 1 to [count], by number. The new phone gets one more first, so its ids are others.
  Future<Map<int, int>> seed(BackupPhone phone, int count) async {
    if (phone == newPhone) await seedSongs(phone.db, [scannedSong(99)]);
    final ids = await seedSongs(phone.db, [for (var i = 1; i <= count; i++) scannedSong(i)]);
    return {for (final (index, id) in ids.indexed) index + 1: id};
  }

  Future<Map<int, (String, DateTime)>> notesOf(BackupPhone phone) async => {
    for (final note in await phone.db.select(phone.db.songNotes).get())
      note.songId: (note.words, note.writtenAt),
  };

  test('a note comes back through a real backup file, on the same song with another id', () async {
    final oldId = (await seed(oldPhone, 1))[1]!;
    final newId = (await seed(newPhone, 1))[1]!;
    expect(newId, isNot(oldId));
    await oldPhone.db.saveSongNote(oldId, 'By the “sea”.\nWith Mira 🌊', written);
    await oldPhone.pickFolder();
    await oldPhone.service.backUpNow();

    final backup = await newPhone.service.read(oldPhone.savedBytes('backup-2026-12-06-0930.zip'));
    final outcome = await newPhone.service.restore(backup);

    expect(await notesOf(newPhone), {newId: ('By the “sea”.\nWith Mira 🌊', written)});
    expect(outcome.shown.notes, 1);
    expect((await newPhone.db.backupCounts()).notes, 1);
  });

  test('they replace the ones of the new phone, twice without doubles, and Undo works', () async {
    final oldIds = await seed(oldPhone, 2);
    final newIds = await seed(newPhone, 2);
    await oldPhone.db.saveSongNote(oldIds[1]!, 'From the backup', written);
    await newPhone.db.saveSongNote(newIds[1]!, 'Mine', DateTime(2026, 12));
    await newPhone.db.saveSongNote(newIds[2]!, 'Mine too', DateTime(2026, 12, 2));
    final before = await notesOf(newPhone);
    final backup = backupFromJson(backupToJson(await oldPhone.service.snapshot()));
    final restored = {newIds[1]!: ('From the backup', written)};

    final outcome = await newPhone.service.restore(backup);
    expect(await notesOf(newPhone), restored);
    await newPhone.service.undo(outcome);
    expect(await notesOf(newPhone), before);

    await newPhone.service.restore(backup);
    await newPhone.service.restore(backup);
    expect(await notesOf(newPhone), restored);
  });

  test('a backup from before notes leaves them alone; one with no notes removes them', () async {
    final id = (await seed(newPhone, 1))[1]!;
    await newPhone.db.saveSongNote(id, 'Mine', written);
    final json = backupToJson(await oldPhone.service.snapshot());
    expect(json['notes'], isEmpty);

    await newPhone.service.restore(backupFromJson({...json}..remove('notes')));
    expect(await notesOf(newPhone), {id: ('Mine', written)});
    await newPhone.service.restore(backupFromJson(json));
    expect(await notesOf(newPhone), isEmpty);
  });

  test('a note without words is skipped, one longer than the app allows stays whole', () async {
    final oldIds = await seed(oldPhone, 2);
    await oldPhone.db.saveSongNote(oldIds[1]!, ' \n', written);
    await oldPhone.db.saveSongNote(oldIds[2]!, 'a' * 500, written);
    final backup = backupFromJson(backupToJson(await oldPhone.service.snapshot()));
    expect([for (final note in backup.notes!) note.words], ['a' * 500]);
  });

  test('a note alone makes a backup; a new, changed or deleted one makes the next', () async {
    final ids = await seed(oldPhone, 2);
    await oldPhone.pickFolder();
    var day = 6;
    Future<BackupSkipReason?> skipReason() async {
      oldPhone.clock.now = DateTime(2026, 12, day++, 9, 30);
      return switch (await oldPhone.service.backUpNow()) {
        BackupWritten() => null,
        BackupSkipped(:final reason) => reason,
      };
    }

    expect(await skipReason(), BackupSkipReason.nothingToBackUp);
    await oldPhone.db.saveSongNote(ids[1]!, 'First', written);
    expect(await skipReason(), isNull);
    expect(await skipReason(), BackupSkipReason.unchanged);
    await oldPhone.db.saveSongNote(ids[2]!, 'Second', written);
    expect(await skipReason(), isNull);
    await oldPhone.db.saveSongNote(ids[2]!, 'Second, changed', written);
    expect(await skipReason(), isNull);
    await oldPhone.db.deleteSongNote(ids[2]!);
    expect(await skipReason(), isNull);
    expect(await skipReason(), BackupSkipReason.unchanged);
  });

  test('a note whose song is not here is counted, and its song named', () async {
    final oldIds = await seed(oldPhone, 2);
    final newIds = await seed(newPhone, 1);
    await oldPhone.db.saveSongNote(oldIds[1]!, 'Here', written);
    await oldPhone.db.saveSongNote(oldIds[2]!, 'Not here', written);

    final outcome = await newPhone.service.restore(await oldPhone.service.snapshot());

    expect(outcome.skips.notes, 1);
    expect(
      [for (final song in outcome.skips.missingSongs) song.fileName],
      [scannedSong(2).fileName],
    );
    expect(await notesOf(newPhone), {newIds[1]!: ('Here', written)});
  });
}
