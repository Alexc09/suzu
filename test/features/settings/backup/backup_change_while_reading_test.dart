import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_folder.dart';
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/settings/backup/backup_view_model.dart';
import 'package:music_player/features/settings/backup/backup_wiring.dart';
import 'package:music_player/features/settings/settings_ports.dart';
import 'package:music_player/platform/backup_folder_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../../data/backup/backup_test_kit.dart';

/// A folder whose next listing waits for [release], as Android's file access can.
class _SlowFolder extends BackupFolder {
  _SlowFolder(super.service, super.store);

  Completer<void>? _started;
  Completer<void>? _released;

  /// Holds the next listing; the future completes once it has begun.
  Future<void> holdNext() {
    _released = Completer();
    return (_started = Completer()).future;
  }

  void release() => _released!.complete();

  @override
  Future<List<FolderFile>> listFiles() async {
    final started = _started;
    final released = _released;
    _started = null;
    final files = await super.listFiles();
    if (started != null) {
      started.complete();
      await released!.future;
    }
    return files;
  }
}

/// A setting changed while Settings › Backup still reads its folder stays changed.
void main() {
  late BackupPhone phone;
  late _SlowFolder folder;
  late ProviderContainer container;
  late List<bool> scheduled;

  setUp(() async {
    phone = BackupPhone();
    await phone.pickFolder();
    folder = _SlowFolder(phone.folderFiles, phone.backupSettings);
    scheduled = [];
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(phone.db),
        sharedSettingsStoreProvider.overrideWithValue(phone.store),
        backupSettingsStoreProvider.overrideWithValue(phone.backupSettings),
        soundServiceProvider.overrideWithValue(phone.sound),
        backupFolderProvider.overrideWithValue(folder),
        backupServiceProvider.overrideWithValue(phone.service),
        automaticBackupScheduleProvider.overrideWithValue(
          ({required isOn}) async => scheduled.add(isOn),
        ),
      ],
    );
    container.listen(backupViewModelProvider, (_, _) {});
    await pumpEventQueue();
  });
  tearDown(() async {
    container.dispose();
    await phone.close();
  });

  BackupViewModel viewModel() => container.read(backupViewModelProvider.notifier);
  BackupSettings shown() => container.read(backupViewModelProvider).settings;
  Future<BackupSettings> saved() => phone.backupSettings.read();

  for (final isTurnedOn in [false, true]) {
    test('Automatic backup turned ${isTurnedOn ? 'on' : 'off'} meanwhile', () async {
      await viewModel().setAutomatic(!isTurnedOn);
      final listing = folder.holdNext();
      final refresh = viewModel().refresh();
      await listing;
      await viewModel().setAutomatic(isTurnedOn);
      folder.release();
      await refresh;
      expect(shown().isAutomatic, isTurnedOn);

      // Another change saves the switch as the user left it.
      await viewModel().setInterval(BackupInterval.weekly);
      expect((await saved()).isAutomatic, isTurnedOn);
      expect((await saved()).interval, BackupInterval.weekly);
      expect(scheduled.last, isTurnedOn);
    });
  }

  test('a change after "Back up now" keeps the time of that backup', () async {
    await phone.service.noteBackupFailed();
    await seedPlaylist(phone.db, 'Evening walk', const []);
    await viewModel().refresh();
    expect(shown().lastFailedAt, isNotNull);
    final listing = folder.holdNext();
    final backup = viewModel().backUpNow();
    await listing;
    final madeAt = (await saved()).lastBackupAt;
    expect(madeAt, isNotNull);
    await viewModel().setInterval(BackupInterval.weekly);
    expect((await saved()).lastBackupAt, madeAt);
    folder.release();
    expect(await backup, isA<BackupSaved>());
    for (final settings in [shown(), await saved()]) {
      expect(settings.interval, BackupInterval.weekly);
      expect(settings.lastBackupAt, madeAt);
      expect(settings.lastFailedAt, isNull);
    }
  });

  test('a slow reading that ends after a newer one does not replace it', () async {
    final listing = folder.holdNext();
    final slow = viewModel().refresh();
    await listing;
    await seedPlaylist(phone.db, 'Evening walk', const []);
    expect(await viewModel().backUpNow(), isA<BackupSaved>());
    final after = container.read(backupViewModelProvider);
    expect(after.backups, hasLength(1));
    folder.release();
    await slow;
    expect(container.read(backupViewModelProvider), after);
  });
}
