import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../platform/file_picker_service.dart';
import '../../../platform/providers.dart';

/// A backup file the user picked: its name as Android shows it, its address, and the path of the app's own copy, null
/// when the file is too big to be a backup. Whoever picks deletes the copy.
typedef PickedBackupFile = ({String name, String address, String? copyPath});

/// Opens Android's file picker for a backup file. Tests swap in a fake.
abstract interface class BackupFilePicker {
  /// Null when the user backs out without picking. No more than [maxBytes] of a file are copied.
  /// Throws [PickedFileUnreadableException] for a file that can't be read, and any other exception
  /// when Android's picker fails.
  Future<PickedBackupFile?> pick({required int maxBytes});
}

class SystemBackupFilePicker implements BackupFilePicker {
  const SystemBackupFilePicker(this._files);

  final FilePickerService _files;

  @override
  Future<PickedBackupFile?> pick({required int maxBytes}) async {
    // Any file type: Android gives zips several MIME types. A wrong file gets the "isn't a
    // backup" sheet instead.
    final file = await _files.pick();
    if (file == null) return null;
    try {
      return (
        name: file.name,
        address: file.address,
        copyPath: await file.copy(maxBytes: maxBytes),
      );
    } on PickedFileTooBigException {
      return (name: file.name, address: file.address, copyPath: null);
    }
  }
}

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => SystemBackupFilePicker(ref.watch(filePickerServiceProvider)),
);
