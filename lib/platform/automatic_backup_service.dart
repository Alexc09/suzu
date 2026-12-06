import 'bridge/bridge.g.dart' as pg;

/// The background backup job (Kotlin `backup/`): a daily check while the app is closed.
abstract interface class AutomaticBackupService {
  /// Starts the daily check when [isOn] (automatic backup on and a folder picked), or cancels it.
  Future<void> setScheduled({required bool isOn});

  /// Returns once no background backup is running (at once when none runs).
  Future<void> waitForBackgroundBackup();
}

/// [AutomaticBackupService] backed by the Kotlin AutomaticBackupBridge.
class PigeonAutomaticBackupService implements AutomaticBackupService {
  PigeonAutomaticBackupService({pg.AutomaticBackupHostApi? hostApi})
    : _hostApi = hostApi ?? pg.AutomaticBackupHostApi();

  final pg.AutomaticBackupHostApi _hostApi;

  @override
  Future<void> setScheduled({required bool isOn}) => _hostApi.setAutomaticBackup(isOn);

  @override
  Future<void> waitForBackgroundBackup() => _hostApi.waitForBackgroundBackup();
}

/// Records what the app asked, for tests.
class FakeAutomaticBackupService implements AutomaticBackupService {
  final List<bool> scheduled = [];
  int waitCount = 0;

  @override
  Future<void> setScheduled({required bool isOn}) async => scheduled.add(isOn);

  @override
  Future<void> waitForBackgroundBackup() async => waitCount++;
}
