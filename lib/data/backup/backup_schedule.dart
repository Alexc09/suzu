import '../settings/backup_settings_store.dart';

/// Whether an automatic backup should be made now: it is on, a folder is picked, and the last
/// backup was made on an earlier day (daily) or at least 7 days of the calendar ago (weekly).
/// Calendar days, not hours, so a backup made at 9:00 is due again the next morning at 8:50.
/// A backup that needed no file (`BackupSettings.lastCheckedAt`) counts too.
bool isAutomaticBackupDue(BackupSettings settings, DateTime now) {
  if (!settings.isAutomaticBackupPossible) return false;
  final last = switch ((settings.lastBackupAt, settings.lastCheckedAt)) {
    (final saved?, final checked?) => saved.isAfter(checked) ? saved : checked,
    (final saved, final checked) => saved ?? checked,
  };
  if (last == null) return true;
  final lastDay = DateTime.utc(last.year, last.month, last.day);
  final today = DateTime.utc(now.year, now.month, now.day);
  return today.difference(lastDay).inDays >= settings.interval.length.inDays;
}
