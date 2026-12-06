import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import 'backup_codec.dart';
import 'backup_document.dart';
import 'backup_file_exception.dart';

/// The one file inside a backup zip.
const String backupEntryName = 'backup.json';

/// A backup file: a zip holding [backupEntryName]. Pure and synchronous: call it in
/// `Isolate.run`.
Uint8List encodeBackupZip(BackupDocument document) {
  final json = utf8.encode(jsonEncode(backupToJson(document)));
  final archive = Archive()..add(ArchiveFile.bytes(backupEntryName, json));
  return ZipEncoder().encodeBytes(archive, modified: document.createdAt);
}

/// Reads a backup file. Throws [BackupFileException]; [maxJsonBytes] stops a file that would
/// unpack to more than that from filling the phone's memory.
BackupDocument decodeBackupZip(List<int> bytes, {required int maxJsonBytes}) {
  if (!_looksLikeZip(bytes)) {
    throw const BackupFileException(BackupFileProblem.notABackup, 'not a zip file');
  }
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes, verify: true);
  } on ArchiveException catch (e) {
    throw BackupFileException(BackupFileProblem.damaged, 'zip: ${e.message}');
  } on FormatException catch (e) {
    throw BackupFileException(BackupFileProblem.damaged, 'zip: ${e.message}');
  }
  final entry = archive.findFile(backupEntryName);
  if (entry == null) {
    throw const BackupFileException(BackupFileProblem.notABackup, 'no $backupEntryName');
  }
  if (entry.size > maxJsonBytes) {
    throw BackupFileException(
      BackupFileProblem.damaged,
      '$backupEntryName is ${entry.size} bytes, over $maxJsonBytes',
    );
  }
  final Object? json;
  try {
    final content = entry.readBytes();
    if (content == null) {
      throw const BackupFileException(BackupFileProblem.damaged, 'empty entry');
    }
    json = jsonDecode(utf8.decode(content));
  } on ArchiveException catch (e) {
    throw BackupFileException(BackupFileProblem.damaged, 'entry: ${e.message}');
  } on FormatException catch (e) {
    throw BackupFileException(BackupFileProblem.damaged, 'JSON: ${e.message}');
  }
  return backupFromJson(json);
}

/// Every zip starts with a local file header ("PK\x03\x04"), or an empty one's end record.
bool _looksLikeZip(List<int> bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x50 &&
    bytes[1] == 0x4B &&
    (bytes[2] == 3 && bytes[3] == 4 || bytes[2] == 5 && bytes[3] == 6);
