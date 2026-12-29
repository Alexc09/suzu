import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';

import '../logic/embedding_codec.dart';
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

/// The list of songs in a backup with songs (Kotlin's `MusicList.FILE_NAME`).
const String backupMusicListEntryName = 'music.json';

/// Whether the zip at [path] says that it holds songs. False for a file that is no whole zip. Reads
/// only the zip's list of files. Throws [FileSystemException] when the file can't be read.
bool holdsMusicList(String path) {
  final input = InputFileStream(path);
  try {
    return ZipDirectory()
        .headers(input, verify: true, files: false)
        .any((header) => header.filename == backupMusicListEntryName);
  } on FileSystemException {
    rethrow;
  } on Object {
    return false; // Broken: reading it as a backup says so.
  } finally {
    input.closeSync();
  }
}

/// Reads a backup file a piece at a time. Throws [BackupFileException], and [FileSystemException]
/// when the file at [path] can't be read; [maxJsonBytes] stops a file that would unpack to more than
/// that from filling the phone's memory. AI results that are damaged or over [maxAnalysisBytes] are
/// left out, chords that are damaged or over [maxChordsBytes] too, and the rest is read.
BackupDocument decodeBackupFile(
  String path, {
  required int maxJsonBytes,
  required int maxAnalysisBytes,
  required int maxChordsBytes,
}) {
  final input = InputFileStream(path);
  try {
    if (!_looksLikeZip(input.peekBytes(4).toUint8List())) {
      throw const BackupFileException(BackupFileProblem.notABackup, 'not a zip file');
    }
    final Archive archive;
    try {
      _refuseLinks(input);
      archive = ZipDecoder().decodeStream(input, verify: true);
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
      json = _jsonOf(entry);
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
  } finally {
    input.closeSync();
  }
}

/// Null when the zip has no chords this app can use.
BackupChords? _readChords(Archive archive, {required int maxBytes}) {
  final json = archive.findFile(backupChordsEntryName);
  if (json == null || json.size > maxBytes) return null;
  try {
    return backupChordsFromJson(_jsonOf(json));
  } on FileSystemException {
    rethrow; // Not the backup's fault: the user can try again and get everything.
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
    return backupAnalysisFromJson(
      _jsonOf(json),
      readEmbeddings: (songCount) => _embeddingsOf(embeddings, songCount),
    );
  } on FileSystemException {
    rethrow; // As for the chords.
  } on Exception {
    return null; // The songs are analysed again; the user's own data must still come back.
  }
}

/// Reads [entry] as JSON while it is unpacked, so its bytes are never all in memory. Its checksum is
/// known only at the end: damage throws after the JSON is read.
Object? _jsonOf(ArchiveFile entry) {
  Object? json;
  final parser = utf8.decoder
      .fuse(const JsonDecoder())
      .startChunkedConversion(
        ChunkedConversionSink<Object?>.withCallback((values) => json = values.single),
      );
  _unpack(entry, parser);
  parser.close();
  return json;
}

/// Cuts [entry] into the embeddings of [songCount] songs while it is unpacked. Each is a list of its
/// own, so one song's result does not keep the others in memory.
List<Uint8List> _embeddingsOf(ArchiveFile entry, int songCount) {
  final expectedBytes = songCount * embeddingBytes;
  if (entry.size != expectedBytes) {
    throw FormatException('${entry.size} bytes of embeddings, not $expectedBytes');
  }
  final cutter = _EmbeddingCutter();
  _unpack(entry, cutter);
  return cutter.embeddings;
}

/// Unpacks [entry] into [sink] a piece at a time. Throws at the end when its size or checksum is not
/// what the zip says.
void _unpack(ArchiveFile entry, Sink<List<int>> sink) {
  final output = SinkOutputStream(sink);
  entry.writeContent(output);
  output.flush();
}

class _EmbeddingCutter implements Sink<List<int>> {
  final List<Uint8List> embeddings = [];

  /// How much of the last of [embeddings] is filled.
  int _filled = embeddingBytes;

  @override
  void add(List<int> piece) {
    var at = 0;
    while (at < piece.length) {
      if (_filled == embeddingBytes) {
        embeddings.add(Uint8List(embeddingBytes));
        _filled = 0;
      }
      final count = min(piece.length - at, embeddingBytes - _filled);
      embeddings.last.setRange(_filled, _filled + count, piece, at);
      _filled += count;
      at += count;
    }
  }

  @override
  void close() {}
}

/// Throws when the zip in [input] holds a symbolic link. The app never writes one, and [ZipDecoder]
/// unpacks each one whole into memory while it opens the zip, before any size can be checked.
void _refuseLinks(InputStream input) {
  final List<ZipFileHeader> headers;
  try {
    headers = ZipDirectory().headers(input, verify: true, files: false).toList();
  } on Error {
    // A broken list of files: ZipDecoder reads it first too, and says so before it unpacks anything.
    return;
  }
  if (!headers.any(_isLink)) return;
  if (!headers.any((header) => header.filename == backupEntryName)) {
    throw const BackupFileException(BackupFileProblem.notABackup, 'no $backupEntryName');
  }
  throw const BackupFileException(BackupFileProblem.damaged, 'zip: holds a link');
}

bool _isLink(ZipFileHeader header) {
  const madeOnUnix = 3;
  const fileTypeMask = 0xF000;
  const linkType = 0xA000;
  return header.versionMadeBy >> 8 == madeOnUnix &&
      (header.externalFileAttributes >> 16) & fileTypeMask == linkType;
}

/// Every zip starts with a local file header ("PK\x03\x04"), or an empty one's end record.
bool _looksLikeZip(List<int> bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x50 &&
    bytes[1] == 0x4B &&
    (bytes[2] == 3 && bytes[3] == 4 || bytes[2] == 5 && bytes[3] == 6);
