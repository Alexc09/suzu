import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/settings/map_parts_store.dart';
import 'package:music_player/features/settings/backup/per_phone_settings.dart';

import 'backup_test_kit.dart';

/// The neighbourhoods the music map shows are in a backup, so a new phone shows the same town.
void main() {
  BackupPhone phoneWith(List<String>? parts) {
    final phone = BackupPhone(settings: {'themeMode': 'light', MapPartsStore.partsKey: ?parts});
    addTearDown(phone.close);
    return phone;
  }

  Object? partsOn(BackupPhone phone) => phone.store.saved[MapPartsStore.partsKey];

  test('they do not belong to this phone alone', () {
    expect(isPerPhoneSetting(MapPartsStore.partsKey), isFalse);
  });

  test('a restore replaces the phone\'s, and Undo brings those back', () async {
    final backup = encodeBackupZip(await phoneWith(['jpop', 'punk']).service.snapshot());
    final phone = phoneWith(['trance']);
    final outcome = await phone.service.restore(await phone.service.read(backup));
    expect(partsOn(phone), ['jpop', 'punk']);
    await phone.service.undo(outcome);
    expect(partsOn(phone), ['trance']);
  });

  test('a backup without the key clears them: the next opening chooses afresh', () async {
    final phone = phoneWith(['trance']);
    final document = BackupDocument(
      createdAt: DateTime.utc(2026, 12),
      settings: const {'themeMode': 'dark'},
    );
    await phone.service.restore(document);
    expect(phone.store.saved, containsPair('themeMode', 'dark'));
    expect(phone.store.saved, isNot(contains(MapPartsStore.partsKey)));
  });
}
