import '../settings/backup_settings_store.dart';

/// Whether an automatic backup should be made now: it is on, a folder is picked, and the last
/// backup was made on an earlier day (daily) or at least 7 days of the calendar ago (weekly).
/// Calendar days, not hours, so a backup made at 9:00 is due again the next morning at 8:50.
bool isAutomaticBackupDue(BackupSettings settings, DateTime now) {
  if (!settings.isAutomatic || settings.folder == null) return false;
  final last = settings.lastBackupAt;
  if (last == null) return true;
  final lastDay = DateTime.utc(last.year, last.month, last.day);
  final today = DateTime.utc(now.year, now.month, now.day);
  return today.difference(lastDay).inDays >= settings.interval.length.inDays;
}
