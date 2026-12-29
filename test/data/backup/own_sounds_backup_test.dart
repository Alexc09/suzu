import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/playback/speed_pitch.dart';
import 'package:music_player/data/settings/effects_store.dart';
import 'package:music_player/data/settings/speed_pitch_store.dart';
import 'package:music_player/data/sound/own_sound.dart';
import 'package:music_player/data/sound/own_sounds_codec.dart';
import 'package:music_player/platform/models.dart';

import 'backup_test_kit.dart';

List<Object?> _savedSounds(List<String> names) => ownSoundsToJson(
  OwnSounds(
    all: [
      for (final (index, name) in names.indexed)
        OwnSound(
          id: '${OwnSound.idStart}$name',
          name: name,
          content: SoundContent(effects: SoundEffects(reverb: 10 + index)),
        ),
    ],
  ),
);

/// "Your sounds" of "EQ & FX" in a backup: they replace the phone's own, but a backup that says
/// nothing about them leaves those alone.
void main() {
  BackupPhone phoneWith(Object? ownSounds) {
    final phone = BackupPhone(
      settings: {'themeMode': 'light', EffectsStore.ownSoundsKey: ?ownSounds},
    );
    addTearDown(phone.close);
    return phone;
  }

  Object? savedOn(BackupPhone phone) => phone.store.saved[EffectsStore.ownSoundsKey];

  /// As a file that was written and read again.
  Future<BackupDocument> backupOf(BackupPhone phone) async =>
      phone.service.read(encodeBackupZip(await phone.service.snapshot()));

  /// A backup whose settings have [ownSounds], or no such key when it is null.
  BackupDocument backupWith(Object? ownSounds) => BackupDocument(
    createdAt: DateTime.utc(2026, 12),
    settings: {'themeMode': 'dark', EffectsStore.ownSoundsKey: ?ownSounds},
  );

  test('a new backup always says which sounds there are, also none', () async {
    for (final (saved, inBackup, count) in [
      (_savedSounds(['Gym', 'Late']), _savedSounds(['Gym', 'Late']), 2),
      (null, <Object?>[], 0),
      ('damaged', <Object?>[], 0),
    ]) {
      final document = await backupOf(phoneWith(saved));
      expect(document.settings![EffectsStore.ownSoundsKey], inBackup);
      expect(document.ownSoundCount, count);
    }
  });

  for (final (what, inBackup) in [
    ('its sounds', _savedSounds(['Train'])),
    ('an empty list', <Object?>[]),
  ]) {
    test('a backup with $what replaces the phone\'s, and Undo brings those back', () async {
      for (final before in [
        _savedSounds(['Gym', 'Late']),
        <Object?>[],
      ]) {
        final phone = phoneWith(before);
        final outcome = await phone.service.restore(backupWith(inBackup));
        expect(savedOn(phone), inBackup);
        await phone.service.undo(outcome);
        expect(savedOn(phone), before);
        expect(phone.store.saved['themeMode'], 'light');
      }
    });
  }

  for (final (what, inBackup) in [('without the key', null), ('with a damaged key', 'damaged')]) {
    test('an old backup $what leaves the phone\'s sounds, and so does its Undo', () async {
      expect(backupWith(inBackup).ownSoundCount, isNull);
      final sounds = _savedSounds(['Gym', 'Late']);
      final phone = phoneWith(sounds);
      final outcome = await phone.service.restore(backupWith(inBackup));
      expect(savedOn(phone), sounds);
      expect(phone.store.saved['themeMode'], 'dark');
      await phone.service.undo(outcome);
      expect(savedOn(phone), sounds);

      final empty = phoneWith(null);
      final emptyOutcome = await empty.service.restore(backupWith(inBackup));
      expect(savedOn(empty), isNull);
      await empty.service.undo(emptyOutcome);
      expect(ownSoundsFromJson(savedOn(empty)), const OwnSounds());
    });
  }

  test('a pitch of +0.3, saved, backed up and restored, is the same +0.3', () async {
    const content = SoundContent(
      effects: SoundEffects(reverb: 30),
      speedPitch: SoundSpeedPitch(pitchSemitones: 0.3),
    );
    final sound = OwnSound(id: '${OwnSound.idStart}bright', name: 'Bright', content: content);
    final from = phoneWith(ownSoundsToJson(OwnSounds(all: [sound])));
    await SpeedPitchStore(from.keyValues).save(
      const SpeedPitch(
        speed: 1,
        pitchSemitones: 0,
      ).lentTo(content.speedPitch).withLoansPlaying(true),
    );
    final to = phoneWith(null);
    await to.service.restore(await backupOf(from));
    expect(ownSoundsFromJson(savedOn(to))!.all.single.content, content);
    final playing = await SpeedPitchStore(to.keyValues).read();
    expect((playing!.pitchHeard, playing.ofSound), (0.3, content.speedPitch));
  });

  test('sounds of older backups keep their pitch: whole, as an int too, and a record\'s', () async {
    // As version 1.3.0 and later wrote them.
    final phone = phoneWith(null);
    await phone.service.restore(
      backupWith(
        jsonDecode(
          '[{"version": 1, "id": "own-1", "name": "Up", "effects": {}, "pitchSemitones": 2},'
          '{"version": 1, "id": "own-2", "name": "Down", "effects": {}, "pitchSemitones": -3.0},'
          '{"version": 1, "id": "own-3", "name": "Record", "effects": {}, "speed": 0.8,'
          ' "pitchSemitones": -3.863137138648348}]',
        ),
      ),
    );
    final sounds = ownSoundsFromJson(savedOn(phone))!;
    expect(sounds.unread, isEmpty);
    expect(
      [for (final sound in sounds.all) sound.content.speedPitch.pitchSemitones],
      [2, -3, -3.863137138648348],
    );
  });

  test('newer and broken entries restore as they are, and only the readable ones count', () async {
    final entries = [
      {'version': 99, 'id': 'own-9', 'name': 'From later', 'shimmer': 4},
      ..._savedSounds(['Gym']),
      {'version': 1, 'id': 'own-8'},
      'broken',
      null,
    ];
    final document = await backupOf(phoneWith(entries));
    expect(document.ownSoundCount, 1);
    final phone = phoneWith(_savedSounds(['Late']));
    await phone.service.restore(document);
    expect(jsonEncode(savedOn(phone)), jsonEncode(entries));
  });
}
