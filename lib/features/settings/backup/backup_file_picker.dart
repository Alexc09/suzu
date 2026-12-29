import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../platform/file_picker_service.dart';
import '../../../platform/providers.dart';

/// A backup file the user picked: its name as Android shows it, its address, and what makes the app's own
/// copy of it. Nothing is copied before, as a backup with songs can be larger than the phone's free room.
typedef PickedBackupFile = ({String name, String address, CopyPickedBackup copy});

/// The path of the app's own copy, which the caller deletes; null when the file is too big to be a
/// backup without songs. Throws [PickedFileUnreadableException] for a file that can't be read.
typedef CopyPickedBackup = Future<String?> Function({required int maxBytes});

/// Opens Android's file picker for a backup file. Tests swap in a fake.
abstract interface class BackupFilePicker {
  /// Null when the user backs out without picking. Throws when Android's picker fails.
  Future<PickedBackupFile?> pick();
}

class SystemBackupFilePicker implements BackupFilePicker {
  const SystemBackupFilePicker(this._files);

  final FilePickerService _files;

  @override
  Future<PickedBackupFile?> pick() async {
    // Any file type: Android gives zips several MIME types. A wrong file gets the "isn't a
    // backup" sheet instead.
    final file = await _files.pick();
    if (file == null) return null;
    return (
      name: file.name,
      address: file.address,
      copy: ({required int maxBytes}) => _copy(file, maxBytes),
    );
  }

  static Future<String?> _copy(PickedFile file, int maxBytes) async {
    try {
      return await file.copy(maxBytes: maxBytes);
    } on PickedFileTooBigException {
      return null;
    }
  }
}

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => SystemBackupFilePicker(ref.watch(filePickerServiceProvider)),
);
