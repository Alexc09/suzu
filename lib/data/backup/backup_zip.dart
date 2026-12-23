import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

import 'backup_analysis.dart';
import 'backup_analysis_codec.dart';
import 'backup_chords.dart';
import 'backup_chords_codec.dart';
import 'backup_codec.dart';
import 'backup_document.dart';
import 'backup_file_exception.dart';

/// The user's data inside a backup zip. The only file older versions of the app look for.
const String backupEntryName = 'backup.json';

/// The AI results, when there are any: everything but the embeddings, and the embeddings.
const String backupAnalysisEntryName = 'analysis.json';
const String backupEmbeddingsEntryName = 'embeddings.bin';

/// The saved chords, when there are any.
const String backupChordsEntryName = 'chords.json';

/// A backup file and its [fingerprint]: the same for two backups that hold the same, whenever
/// they were made and by which version of the app.
typedef EncodedBackup = ({Uint8List bytes, String fingerprint});

/// A backup file: a zip holding [backupEntryName], [analysis]'s two files (at most
/// [maxAnalysisBytes] together) and [chords]' file (at most [maxChordsBytes]). Pure and synchronous: call it in `Isolate.run`.
Uint8List encodeBackupZip(
  BackupDocument document, {
  BackupAnalysis? analysis,
  int maxAnalysisBytes = 0,
  BackupChords? chords,
  int maxChordsBytes = 0,
}) => encodeBackup(
  document,
  analysis: analysis,
  maxAnalysisBytes: maxAnalysisBytes,
  chords: chords,
  maxChordsBytes: maxChordsBytes,
).bytes;

/// As [encodeBackupZip], with the file's fingerprint: a hash of every file in the zip, with
/// `createdAt`, `appVersion` and when each sound output last connected left out of
/// [backupEntryName].
EncodedBackup encodeBackup(
  BackupDocument document, {
  BackupAnalysis? analysis,
  int maxAnalysisBytes = 0,
  BackupChords? chords,
  int maxChordsBytes = 0,
}) {
  final documentJson = backupToJson(document);
  final json = utf8.encode(jsonEncode(documentJson));
  final archive = Archive()..add(ArchiveFile.bytes(backupEntryName, json));
  final sameContent = {...documentJson}
    ..remove('createdAt')
    ..remove('appVersion');
  if (document.soundSettings case final sound?) {
    sameContent['soundSettings'] = _withoutConnectionTimes(sound);
  }
  final fingerprintParts = <(String, List<int>)>[
    (backupEntryName, utf8.encode(jsonEncode(sameContent))),
  ];
  final encoded = analysis == null
      ? null
      : encodeBackupAnalysis(analysis, maxBytes: maxAnalysisBytes);
  if (encoded != null) {
    archive
      ..add(ArchiveFile.bytes(backupAnalysisEntryName, encoded.json))
      // Not compressed: float values hardly shrink, and it would take most of the time.
      ..add(
        ArchiveFile.noCompress(
          backupEmbeddingsEntryName,
          encoded.embeddings.length,
          encoded.embeddings,
        ),
      );
    fingerprintParts
      ..add((backupAnalysisEntryName, encoded.json))
      ..add((backupEmbeddingsEntryName, encoded.embeddings));
  }
  final encodedChords = chords == null
      ? null
      : encodeBackupChords(chords, maxBytes: maxChordsBytes);
  if (encodedChords != null) {
    archive.add(ArchiveFile.bytes(backupChordsEntryName, encodedChords));
    fingerprintParts.add((backupChordsEntryName, encodedChords));
  }
  return (
    bytes: ZipEncoder().encodeBytes(archive, modified: document.createdAt),
    fingerprint: _fingerprintOf(fingerprintParts),
  );
}

/// [sound] without `lastConnectedMs`: Kotlin sets it to now each time the app starts, without the
/// user changing anything.
Map<String, Object?> _withoutConnectionTimes(Map<String, Object?> sound) => {
  ...sound,
  if (sound['outputs'] case final List<Object?> outputs)
    'outputs': [
      for (final output in outputs)
        output is Map<String, Object?> ? ({...output}..remove('lastConnectedMs')) : output,
    ],
};

/// SHA-256 over each part's name, length and bytes, so moving bytes between parts changes it.
String _fingerprintOf(List<(String, List<int>)> parts) {
  late Digest digest;
  final hasher = sha256.startChunkedConversion(
    ChunkedConversionSink<Digest>.withCallback((digests) => digest = digests.single),
  );
  for (final (name, bytes) in parts) {
    hasher
      ..add(utf8.encode('$name ${bytes.length}\n'))
      ..add(bytes);
  }
  hasher.close();
  return digest.toString();
}

/// Reads a backup file. Throws [BackupFileException]; [maxJsonBytes] stops a file that would
/// unpack to more than that from filling the phone's memory. AI results that are damaged or over
/// [maxAnalysisBytes] are left out, chords that are damaged or over [maxChordsBytes] too, and the
/// rest is read.
BackupDocument decodeBackupZip(
  List<int> bytes, {
  required int maxJsonBytes,
  required int maxAnalysisBytes,
  required int maxChordsBytes,
}) {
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
  return backupFromJson(
    json,
    analysis: _readAnalysis(archive, maxBytes: maxAnalysisBytes),
    chords: _readChords(archive, maxBytes: maxChordsBytes),
  );
}

/// Null when the zip has no chords this app can use.
BackupChords? _readChords(Archive archive, {required int maxBytes}) {
  final json = archive.findFile(backupChordsEntryName);
  if (json == null || json.size > maxBytes) return null;
  try {
    return decodeBackupChords(_contentOf(json));
  } on Exception {
    return null; // The user can analyse a song again; their own data must still come back.
  }
}

/// Null when the zip has no AI results this app can use.
BackupAnalysis? _readAnalysis(Archive archive, {required int maxBytes}) {
  final json = archive.findFile(backupAnalysisEntryName);
  final embeddings = archive.findFile(backupEmbeddingsEntryName);
  if (json == null || embeddings == null || json.size + embeddings.size > maxBytes) return null;
  try {
    return decodeBackupAnalysis(
      _contentOf(json),
      readEmbeddings: (expectedBytes) => embeddings.size == expectedBytes
          ? _contentOf(embeddings)
          : throw FormatException('${embeddings.size} bytes of embeddings, not $expectedBytes'),
    );
  } on Exception {
    return null; // The songs are analysed again; the user's own data must still come back.
  }
}

Uint8List _contentOf(ArchiveFile entry) =>
    entry.readBytes() ?? (throw FormatException('${entry.name} is empty'));

/// Every zip starts with a local file header ("PK\x03\x04"), or an empty one's end record.
bool _looksLikeZip(List<int> bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x50 &&
    bytes[1] == 0x4B &&
    (bytes[2] == 3 && bytes[3] == 4 || bytes[2] == 5 && bytes[3] == 6);
