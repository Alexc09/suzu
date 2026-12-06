import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A backup file the user picked: its name as Android shows it, and its bytes.
typedef PickedBackupFile = ({String name, Uint8List bytes});

/// Opens Android's file picker for a backup file. Tests swap in a fake.
abstract interface class BackupFilePicker {
  /// Null when the user backs out without picking.
  Future<PickedBackupFile?> pick();
}

class SystemBackupFilePicker implements BackupFilePicker {
  const SystemBackupFilePicker();

  @override
  Future<PickedBackupFile?> pick() async {
    // Any file type: Android gives zips several MIME types. A wrong file gets the "isn't a
    // backup" sheet instead.
    final file = await FilePicker.pickFile();
    if (file == null) return null;
    return (name: file.name, bytes: Uint8List.fromList(await file.readAsBytes()));
  }
}

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (ref) => const SystemBackupFilePicker(),
);
