import 'package:flutter/services.dart';

import 'backup_folder_service.dart';
import 'bridge/bridge.g.dart' as pg;

/// [BackupFolderService] backed by the Kotlin BackupFolderBridge.
class PigeonBackupFolderService implements BackupFolderService {
  PigeonBackupFolderService({pg.BackupFolderHostApi? hostApi})
    : _hostApi = hostApi ?? pg.BackupFolderHostApi();

  final pg.BackupFolderHostApi _hostApi;

  @override
  Future<String> writeFile(String treeUri, String fileName, Uint8List bytes) =>
      _asFolderErrors(() => _hostApi.writeFile(treeUri, fileName, bytes));

  @override
  Future<String> writeFileFrom(String treeUri, String fileName, String sourcePath) =>
      _asFolderErrors(() => _hostApi.writeFileFrom(treeUri, fileName, sourcePath));

  @override
  Future<List<FolderFile>> listFiles(String treeUri) => _asFolderErrors(() async {
    final files = await _hostApi.listFiles(treeUri);
    return [
      for (final file in files)
        FolderFile(
          name: file.name,
          sizeBytes: file.sizeBytes,
          modifiedAt: file.modifiedAtMs <= 0
              ? null
              : DateTime.fromMillisecondsSinceEpoch(file.modifiedAtMs),
        ),
    ];
  });

  @override
  Future<String?> copyFile(String treeUri, String fileName, {required int maxBytes}) =>
      _asFolderErrors(() => _hostApi.copyFile(treeUri, fileName, maxBytes));

  @override
  Future<void> deleteFile(String treeUri, String fileName) =>
      _asFolderErrors(() => _hostApi.deleteFile(treeUri, fileName));

  Future<T> _asFolderErrors<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PlatformException catch (error) {
      final failure = BackupFolderFailure.fromPlatformCode(error.code);
      if (failure == null) rethrow;
      throw BackupFolderException(failure, error.message ?? failure.name);
    }
  }
}
