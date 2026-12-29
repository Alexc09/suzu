import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/backup_folder_service.dart';
import 'package:music_player/platform/file_picker_service.dart';
import 'package:music_player/platform/phone_full.dart';
import 'package:music_player/platform/song_restore_service.dart';

void main() {
  test('every way to open a backup tells a full phone apart', () {
    final folderFailure = BackupFolderFailure.fromPlatformCode(phoneFullCode);
    expect(folderFailure, BackupFolderFailure.phoneFull);
    for (final error in <Object>[
      PlatformException(code: phoneFullCode),
      PickedFileUnreadableException('a.zip', PlatformException(code: phoneFullCode)),
      BackupFolderException(folderFailure!, 'full'),
      const SongRestoreException('full', isPhoneFull: true),
    ]) {
      expect(meansPhoneIsFull(error), isTrue, reason: '$error');
    }
    for (final error in <Object>[
      PlatformException(code: 'picked-file-unreadable'),
      const PickedFileUnreadableException('a.zip', 'gone'),
      const BackupFolderException(BackupFolderFailure.readFailed, 'gone'),
      const SongRestoreException('gone'),
      Exception('gone'),
    ]) {
      expect(meansPhoneIsFull(error), isFalse, reason: '$error');
    }
  });
}
