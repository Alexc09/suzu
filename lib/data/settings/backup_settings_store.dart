import 'key_value_settings.dart';

/// How often an automatic backup is made.
enum BackupInterval {
  daily(Duration(days: 1)),
  weekly(Duration(days: 7));

  const BackupInterval(this.length);

  final Duration length;
}

/// The last backup file the app saved, and the fingerprint of what it holds.
typedef LastSavedBackup = ({String fingerprint, String fileName});

/// The backup folder the user picked: a Storage Access Framework tree URI, and its name.
typedef BackupFolderChoice = ({String treeUri, String label});

/// Settings › Backup's own settings. They belong to this phone, so a backup never holds them
/// ([isPerPhoneKey]): the folder grant works only on the phone that made it.
class BackupSettings {
  const BackupSettings({
    this.folder,
    this.isAutomatic = true,
    this.interval = BackupInterval.daily,
    this.lastBackupAt,
    this.lastFailedAt,
    this.lastCheckedAt,
  });

  final BackupFolderChoice? folder;
  final bool isAutomatic;
  final BackupInterval interval;

  /// When the last backup (automatic or not) was saved in the folder.
  final DateTime? lastBackupAt;

  /// Set when a backup could not be saved; cleared by the next backup that is.
  final DateTime? lastFailedAt;

  /// When a backup was due or asked for but no file was needed: the app held nothing of the user's yet, or
  /// the last backup it saved still holds all of it. Counts as a backup for the schedule.
  final DateTime? lastCheckedAt;

  /// Automatic backup is on and has a folder to write to (so the background job should run).
  bool get isAutomaticBackupPossible => isAutomatic && folder != null;

  BackupSettings copyWith({
    BackupFolderChoice? Function()? folder,
    bool? isAutomatic,
    BackupInterval? interval,
    DateTime? Function()? lastBackupAt,
    DateTime? Function()? lastFailedAt,
    DateTime? Function()? lastCheckedAt,
  }) => BackupSettings(
    folder: folder == null ? this.folder : folder(),
    isAutomatic: isAutomatic ?? this.isAutomatic,
    interval: interval ?? this.interval,
    lastBackupAt: lastBackupAt == null ? this.lastBackupAt : lastBackupAt(),
    lastFailedAt: lastFailedAt == null ? this.lastFailedAt : lastFailedAt(),
    lastCheckedAt: lastCheckedAt == null ? this.lastCheckedAt : lastCheckedAt(),
  );

  @override
  bool operator ==(Object other) =>
      other is BackupSettings &&
      other.folder == folder &&
      other.isAutomatic == isAutomatic &&
      other.interval == interval &&
      other.lastBackupAt == lastBackupAt &&
      other.lastFailedAt == lastFailedAt &&
      other.lastCheckedAt == lastCheckedAt;

  @override
  int get hashCode =>
      Object.hash(folder, isAutomatic, interval, lastBackupAt, lastFailedAt, lastCheckedAt);
}

class BackupSettingsStore {
  BackupSettingsStore(this._settings);

  final KeyValueSettings _settings;

  /// Every key of this store starts with this, so [isPerPhoneKey] covers keys added later.
  static const String keyPrefix = 'backup.';
  static const String folderUriKey = '${keyPrefix}folderUri';
  static const String folderLabelKey = '${keyPrefix}folderLabel';
  static const String isAutomaticKey = '${keyPrefix}automatic';
  static const String intervalKey = '${keyPrefix}interval';
  static const String lastBackupAtKey = '${keyPrefix}lastBackupAt';
  static const String lastFailedAtKey = '${keyPrefix}lastFailedAt';
  static const String lastCheckedAtKey = '${keyPrefix}lastCheckedAt';

  /// "Include your songs": "Back up now" makes a backup with all songs.
  static const String includesSongsKey = '${keyPrefix}includesSongs';

  /// The fingerprint (`encodeBackup`) and file name of the last backup the app saved.
  static const String lastSavedFingerprintKey = '${keyPrefix}lastSavedFingerprint';
  static const String lastSavedFileKey = '${keyPrefix}lastSavedFile';

  static bool isPerPhoneKey(String key) => key.startsWith(keyPrefix);

  /// A missing or wrong-type value reads as its default.
  Future<BackupSettings> read() async {
    const defaults = BackupSettings();
    final uri = await _settings.read(folderUriKey);
    final label = await _settings.read(folderLabelKey);
    final isAutomatic = await _settings.read(isAutomaticKey);
    final interval = await _settings.read(intervalKey);
    return BackupSettings(
      folder: uri is String && label is String ? (treeUri: uri, label: label) : null,
      isAutomatic: isAutomatic is bool ? isAutomatic : defaults.isAutomatic,
      interval:
          BackupInterval.values.where((value) => value.name == interval).firstOrNull ??
          defaults.interval,
      lastBackupAt: _timeOf(await _settings.read(lastBackupAtKey)),
      lastFailedAt: _timeOf(await _settings.read(lastFailedAtKey)),
      lastCheckedAt: _timeOf(await _settings.read(lastCheckedAtKey)),
    );
  }

  Future<void> save(BackupSettings value) => _settings.writeAll({
    folderUriKey: value.folder?.treeUri,
    folderLabelKey: value.folder?.label,
    isAutomaticKey: value.isAutomatic,
    intervalKey: value.interval.name,
    lastBackupAtKey: value.lastBackupAt?.toUtc().toIso8601String(),
    lastFailedAtKey: value.lastFailedAt?.toUtc().toIso8601String(),
    lastCheckedAtKey: value.lastCheckedAt?.toUtc().toIso8601String(),
  });

  /// The last backup the app saved, or null before the first (or when the value is damaged).
  /// Kept apart from [save], so settings read before a backup never write an older one back.
  Future<LastSavedBackup?> readLastSaved() async {
    final fingerprint = await _settings.read(lastSavedFingerprintKey);
    final fileName = await _settings.read(lastSavedFileKey);
    return fingerprint is String && fileName is String
        ? (fingerprint: fingerprint, fileName: fileName)
        : null;
  }

  Future<void> saveLastSaved(LastSavedBackup value) => _settings.writeAll({
    lastSavedFingerprintKey: value.fingerprint,
    lastSavedFileKey: value.fileName,
  });

  /// Off until the user switches it on. Apart from [save], as [readLastSaved].
  Future<bool> readIncludesSongs() async => await _settings.read(includesSongsKey) == true;

  Future<void> saveIncludesSongs(bool value) => _settings.writeAll({includesSongsKey: value});

  static DateTime? _timeOf(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toLocal() : null;
}
