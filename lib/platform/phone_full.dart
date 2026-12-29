import 'package:flutter/services.dart';

import 'backup_folder_service.dart';
import 'file_picker_service.dart';
import 'song_restore_service.dart';

/// The error code Kotlin sends when the phone has no room left (PhoneFullCode.kt).
const phoneFullCode = 'phone-full';

/// Whether opening a file failed with [error] because the phone is full.
bool meansPhoneIsFull(Object error) => switch (error) {
  SongRestoreException(:final isPhoneFull) => isPhoneFull,
  BackupFolderException(:final failure) => failure == BackupFolderFailure.phoneFull,
  PickedFileUnreadableException(:final cause) => meansPhoneIsFull(cause),
  PlatformException(:final code) => code == phoneFullCode,
  _ => false,
};
