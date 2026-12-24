import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'backup_folder_service.dart';

/// In-memory [BackupFolderService] for tests and screen work: folders by tree URI, files by name.
/// A test can make a folder unavailable or make the next write fail.
class FakeBackupFolderService implements BackupFolderService {
  /// When set, a write waits for it.
  Completer<void>? writeGate;

  final Map<String, Map<String, ({Uint8List bytes, DateTime modifiedAt})>> filesByFolder = {};

  /// Tree URIs whose folder is gone or no longer allowed: every call throws.
  final Set<String> unavailableFolders = {};

  /// When set, the next write throws it (and then clears it).
  BackupFolderException? nextWriteFailure;

  /// Where [copyFile] put its copies, which the caller deletes.
  final List<String> copyPaths = [];

  /// Called with the path of each new copy.
  void Function(String path)? onCopied;

  /// The time a written file gets; tests move it.
  DateTime now = DateTime(2026, 12, 6, 9);

  Map<String, ({Uint8List bytes, DateTime modifiedAt})> _folder(String treeUri) {
    if (unavailableFolders.contains(treeUri)) {
      throw const BackupFolderException(
        BackupFolderFailure.folderUnavailable,
        'The backup folder is gone',
      );
    }
    return filesByFolder.putIfAbsent(treeUri, () => {});
  }

  /// Puts a file in the folder without going through [writeFile].
  void addFile(String treeUri, String fileName, List<int> bytes, {DateTime? modifiedAt}) =>
      filesByFolder.putIfAbsent(treeUri, () => {})[fileName] = (
        bytes: Uint8List.fromList(bytes),
        modifiedAt: modifiedAt ?? now,
      );

  @override
  Future<String> writeFile(String treeUri, String fileName, Uint8List bytes) async {
    await writeGate?.future;
    final folder = _folder(treeUri);
    final failure = nextWriteFailure;
    if (failure != null) {
      nextWriteFailure = null;
      throw failure;
    }
    final name = fileName.trim();
    if (name.isEmpty || name.split('').every((c) => c == '.')) {
      throw BackupFolderException(
        BackupFolderFailure.invalidFileName,
        '"$fileName" is not a usable file name',
      );
    }
    folder[name] = (bytes: Uint8List.fromList(bytes), modifiedAt: now);
    return name;
  }

  // Not async file reading: that never ends under a widget test's fake clock.
  @override
  Future<String> writeFileFrom(String treeUri, String fileName, String sourcePath) =>
      writeFile(treeUri, fileName, File(sourcePath).readAsBytesSync());

  @override
  Future<List<FolderFile>> listFiles(String treeUri) async => [
    for (final MapEntry(key: name, value: file) in _folder(treeUri).entries)
      FolderFile(name: name, sizeBytes: file.bytes.length, modifiedAt: file.modifiedAt),
  ];

  @override
  Future<String?> copyFile(String treeUri, String fileName, {required int maxBytes}) async {
    final file = _folder(treeUri)[fileName];
    if (file == null) {
      throw BackupFolderException(BackupFolderFailure.fileNotFound, '$fileName is not there');
    }
    if (file.bytes.length > maxBytes) return null;
    final path = '${Directory.systemTemp.path}/backup-copy-$pid-${copyPaths.length}-$fileName';
    copyPaths.add(path);
    File(path).writeAsBytesSync(file.bytes);
    onCopied?.call(path);
    return path;
  }

  @override
  Future<void> deleteFile(String treeUri, String fileName) async =>
      _folder(treeUri).remove(fileName);
}
