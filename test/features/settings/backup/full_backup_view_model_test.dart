import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/full_backup_service.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/features/settings/backup/backup_view_model.dart';
import 'package:music_player/features/settings/backup/full_backup_view_model.dart';
import 'package:music_player/features/settings/backup/per_phone_settings.dart';
import 'package:music_player/platform/full_backup_service.dart';

import 'full_backup_kit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  FullBackupViewState stateOf(ProviderContainer c) => c.read(fullBackupViewModelProvider);
  FullBackupViewModel modelOf(ProviderContainer c) => c.read(fullBackupViewModelProvider.notifier);

  test('the switch is off at first, stays on, and belongs to this phone', () async {
    final phone = FullBackupPhone();
    await phone.addSongs();
    final first = phone.container();
    await modelOf(first).refresh();
    expect(stateOf(first).isOffered, isTrue);
    expect(await modelOf(first).isWanted(), isFalse);
    await modelOf(first).choose(includesSongs: true);

    final restarted = phone.container();
    expect(await modelOf(restarted).isWanted(), isTrue, reason: 'also before the page read it');
    expect(isPerPhoneSetting(BackupSettingsStore.includesSongsKey), isTrue);
  });

  test('a phone too full to save the switch puts it back', () async {
    final phone = FullBackupPhone();
    await phone.addSongs();
    final container = phone.container();
    await modelOf(container).refresh();
    phone.settings.isFull = true;
    await expectLater(modelOf(container).choose(includesSongs: true), throwsException);
    expect(stateOf(container).isOn, isFalse);
  });

  test('nothing is offered without songs, or where such backups can not be made', () async {
    final empty = FullBackupPhone(isOn: true).container();
    expect(await modelOf(empty).isWanted(), isFalse);

    final other = FullBackupPhone(isOn: true);
    await other.addSongs();
    other.jobs.isAvailable = false;
    final container = other.container();
    expect(await modelOf(container).isWanted(), isFalse);
    expect(stateOf(container).isOffered, isFalse);
  });

  test('a second start does nothing while the first runs', () async {
    final phone = FullBackupPhone(isOn: true);
    await phone.addSongs();
    final container = phone.container();
    final starts = await Future.wait([modelOf(container).start(), modelOf(container).start()]);
    expect(starts, unorderedEquals([FullBackupStart.started, FullBackupStart.alreadyRunning]));
    expect(await modelOf(container).start(), FullBackupStart.alreadyRunning);
    expect(phone.jobs.started, hasLength(1));
    expect(stateOf(container).isBusy, isTrue);
  });

  test('a start that fails shows as failed, also on a full phone, and works again', () async {
    final phone = FullBackupPhone(isOn: true);
    await phone.addSongs();
    final container = phone.container();
    phone.isTemporaryFull = true;
    await modelOf(container).start();
    expect(stateOf(container).end, isA<FullBackupFailed>());
    phone.isTemporaryFull = false;
    phone.jobs.nextStartFailure = const FullBackupException('no');
    await modelOf(container).start();
    expect(stateOf(container).end, isA<FullBackupFailed>());
    expect(stateOf(container).isBusy, isFalse);
    expect(await modelOf(container).start(), FullBackupStart.started);
    await container.read(backupViewModelProvider.notifier).refresh();
    expect(
      container.read(backupViewModelProvider).hasLastBackupFailed,
      isFalse,
      reason: 'the usual backups know nothing of it',
    );
  });

  final ends = <String, FullBackupEnd>{
    'saved': saved(null),
    'songs left out': saved(null, leftOut: 2),
    'no room': const FullBackupNoRoom(folder: backupsFolder, neededBytes: 9, freeBytes: 1),
    'card limit': const FullBackupCardLimit(folder: backupsFolder, neededBytes: 9),
    'folder gone': const FullBackupFolderGone(folder: backupsFolder),
    'no song readable': const FullBackupNoSongReadable(folder: backupsFolder, leftOut: []),
    'stopped': const FullBackupStopped(folder: backupsFolder),
    'cut off': const FullBackupCutOff(folder: null),
    'failed': const FullBackupFailed(folder: backupsFolder),
  };
  for (final MapEntry(key: name, value: end) in ends.entries) {
    test('the end "$name" stays, also over a restart, until it was seen', () async {
      final phone = FullBackupPhone(isOn: true);
      await phone.addSongs();
      final container = phone.container();
      await modelOf(container).start();
      phone.jobs.end((_) => end);
      await pumpEventQueue();
      expect(stateOf(container).end, same(end));
      expect(stateOf(container).isBusy, isFalse);
      expect(stateOf(container).hasCard, !{'saved', 'songs left out', 'stopped'}.contains(name));
      expect(isToldByMessage(end), {'saved', 'stopped'}.contains(name));

      final restarted = phone.container();
      modelOf(restarted);
      await pumpEventQueue();
      expect(stateOf(restarted).end, same(end));
      await modelOf(restarted).forget(end);
      final again = phone.container();
      modelOf(again);
      await pumpEventQueue();
      expect(stateOf(again).job, isNull);
    });
  }

  test('forgetting an end leaves a newer backup alone', () async {
    final phone = FullBackupPhone(isOn: true);
    await phone.addSongs();
    final container = phone.container();
    final old = saved(null);
    await modelOf(container).start();
    phone.jobs.end((_) => old);
    await pumpEventQueue();
    await modelOf(container).start();
    phone.jobs.end((folder) => FullBackupStopped(folder: folder));
    await pumpEventQueue();
    await modelOf(container).forget(old);
    expect(stateOf(container).end, isA<FullBackupStopped>());
  });

  test('a message about an end is told once', () {
    final model = modelOf(FullBackupPhone().container());
    final end = saved(null);
    expect(model.claimMessage(end), isTrue);
    expect(model.claimMessage(end), isFalse);
  });
}
