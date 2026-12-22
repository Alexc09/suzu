import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/files/read_at_most.dart';

/// A backup file the user picked: its name as Android shows it, and its bytes, null when it is too
/// big to be a backup.
typedef PickedBackupFile = ({String name, Uint8List? bytes});

/// Opens Android's file picker for a backup file. Tests swap in a fake.
abstract interface class BackupFilePicker {
  /// Null when the user backs out without picking. No more than [maxBytes] of a file are read.
  Future<PickedBackupFile?> pick({required int maxBytes});
}

class SystemBackupFilePicker implements BackupFilePicker {
  const SystemBackupFilePicker();

  @override
  Future<PickedBackupFile?> pick({required int maxBytes}) async {
    // Any file type: Android gives zips several MIME types. A wrong file gets the "isn't a
    // backup" sheet instead.
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    final bytes = await readAtMost(
      maxBytes: maxBytes,
      length: await file.length(),
      openRead: file.readAsByteStream,
    );
    return (name: file.name, bytes: bytes);
  }
}

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => const SystemBackupFilePicker(),
);
