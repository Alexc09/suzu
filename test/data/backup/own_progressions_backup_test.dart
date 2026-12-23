import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_codec.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/queries/own_progression_queries.dart';

import 'backup_test_kit.dart';

/// The user's own chord progressions in backups: the `ownProgressions` key, restore and its Undo.
void main() {
  OwnProgression own(String id, String name) => OwnProgression(
    id: id,
    name: name,
    steps: const [OwnStep(1), OwnStep(7, accidental: -1), OwnStep(4, accidental: 1, isMinor: true)],
    createdAt: DateTime.utc(2026, 12, 1).toLocal(),
  );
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

  test('they replace the ones of the new phone, twice without doubles, and Undo works', () async {
    await oldPhone.db.putOwnProgression(own('own-1', 'Rainy day'));
    await newPhone.db.putOwnProgression(own('own-2', 'Old one'));
    final json = backupToJson(await oldPhone.service.snapshot());
    final outcome = await newPhone.service.restore(backupFromJson(json));
    expect(await newPhone.db.readOwnProgressions(), [own('own-1', 'Rainy day')]);
    await newPhone.service.undo(outcome);
    expect(await newPhone.db.readOwnProgressions(), [own('own-2', 'Old one')]);

    await newPhone.service.restore(backupFromJson(json));
    await newPhone.service.restore(backupFromJson(json));
    expect(await newPhone.db.readOwnProgressions(), [own('own-1', 'Rainy day')]);
  });

  test('a backup from before they existed leaves them alone', () async {
    await newPhone.db.putOwnProgression(own('own-2', 'Mine'));
    final json = backupToJson(await oldPhone.service.snapshot())..remove('ownProgressions');
    await newPhone.service.restore(backupFromJson(json));
    expect(await newPhone.db.readOwnProgressions(), [own('own-2', 'Mine')]);
  });

  test('one that only a newer version of the app can read is skipped', () async {
    await oldPhone.db.putOwnProgression(own('own-1', 'Rainy day'));
    final json = backupToJson(await oldPhone.service.snapshot());
    (json['ownProgressions']! as List).add({
      'id': 'own-9',
      'name': 'From later',
      'steps': ['1', '9', '4'],
      'createdAt': '2026-12-01T00:00:00.000Z',
    });
    await newPhone.service.restore(backupFromJson(json));
    expect(await newPhone.db.readOwnProgressions(), [own('own-1', 'Rainy day')]);
  });
}
