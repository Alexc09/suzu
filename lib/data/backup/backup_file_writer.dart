import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../playlist_import/playlist_importer.dart' show BackgroundRunner;
import 'backup_analysis.dart';
import 'backup_analysis_codec.dart';
import 'backup_chords.dart';
import 'backup_chords_codec.dart';
import 'backup_codec.dart';
import 'backup_document.dart';
import 'backup_zip.dart';

/// One file of the backup zip, whole in a temporary file at [path].
typedef _Part = ({String name, String path, int length, bool isCompressed});

/// Bytes read and written at once.
const int _pieceBytes = 256 * 1024;

/// Puts a backup file together in [_folder], so that never more than one step of songs is in
/// memory: each file of the zip is written to a temporary file first, then hashed
/// ([fingerprint]) and zipped ([zip]). Add the AI results before the chords, as
/// they are in the zip. The folder's owner deletes it.
///
/// Every method throws [FileSystemException] when the phone is full, or when a file is not as this
/// class left it (Android may clear the app's cache folder at any time).
class BackupFileWriter {
  BackupFileWriter(this._folder, this._runInBackground);

  final Directory _folder;
  final BackgroundRunner _runInBackground;
  final List<_Part> _parts = [];

  /// `backup.json` without what differs between two backups that hold the same.
  _Part? _sameContent;

  String _pathOf(String name) => p.join(_folder.path, name);

  Future<void> addDocument(BackupDocument document) async {
    final path = _pathOf(backupEntryName);
    final sameContentPath = _pathOf('same-content.json');
    final lengths = await _writeDocument(_runInBackground, document, path, sameContentPath);
    // The first file of the zip.
    _parts.insert(0, (
      name: backupEntryName,
      path: path,
      length: lengths.document,
      isCompressed: true,
    ));
    _sameContent = (
      name: backupEntryName,
      path: sameContentPath,
      length: lengths.sameContent,
      isCompressed: true,
    );
  }

  /// Adds the AI results' two files, at most [maxBytes] together, or nothing when no song of
  /// [steps] can be saved. Returns whether [steps] had any song.
  Future<bool> addAnalysis(
    Stream<List<BackupSongAnalysis>> steps, {
    required int maxBytes,
  }) async {
    final jsonPath = _pathOf(backupAnalysisEntryName);
    final embeddingsPath = _pathOf(backupEmbeddingsEntryName);
    var written = (json: 0, embeddings: 0, isFull: false);
    var hasSongs = false;
    await for (final songs in steps) {
      hasSongs = true;
      written = await _appendAnalysis(
        _runInBackground,
        songs,
        jsonPath: jsonPath,
        jsonLength: written.json,
        embeddingsPath: embeddingsPath,
        embeddingsLength: written.embeddings,
        maxBytes: maxBytes,
      );
      if (written.isFull) break;
    }
    if (written.embeddings > 0) {
      final jsonLength = _append(jsonPath, backupSongListEnd, at: written.json);
      _parts
        ..add((
          name: backupAnalysisEntryName,
          path: jsonPath,
          length: jsonLength,
          isCompressed: true,
        ))
        // Not compressed: float values hardly shrink, and it would take most of the time.
        ..add((
          name: backupEmbeddingsEntryName,
          path: embeddingsPath,
          length: written.embeddings,
          isCompressed: false,
        ));
    }
    return hasSongs;
  }

  /// Adds the chords' file, at most [maxBytes], or nothing when no song of [steps] can be saved.
  /// Returns whether [steps] had any song.
  Future<bool> addChords(Stream<List<BackupSongChords>> steps, {required int maxBytes}) async {
    final path = _pathOf(backupChordsEntryName);
    var written = (json: 0, isFull: false);
    var hasSongs = false;
    await for (final songs in steps) {
      hasSongs = true;
      written = await _appendChords(
        _runInBackground,
        songs,
        path: path,
        length: written.json,
        maxBytes: maxBytes,
      );
      if (written.isFull) break;
    }
    if (written.json > backupChordsJsonStart.length) {
      final length = _append(path, backupSongListEnd, at: written.json);
      _parts.add((name: backupChordsEntryName, path: path, length: length, isCompressed: true));
    }
    return hasSongs;
  }

  /// The same for two backups that hold the same, whenever they were made and by which version of
  /// the app: a hash of every file in the zip, with `createdAt`, `appVersion` and when each sound
  /// output last connected left out of [backupEntryName].
  Future<String> fingerprint() => _hash(_runInBackground, [
    _sameContent!,
    for (final part in _parts)
      if (part.name != backupEntryName) part,
  ]);

  /// Zips the files, deletes them, and returns the zip. [modified] is the time its files get.
  Future<({String path, int sizeBytes})> zip({required DateTime modified}) async {
    final path = _pathOf('backup.zip');
    final sizeBytes = await _zipParts(_runInBackground, _parts, path, modified);
    return (path: path, sizeBytes: sizeBytes);
  }

  // The background work is in static methods, so that it takes only their arguments along.

  static Future<({int document, int sameContent})> _writeDocument(
    BackgroundRunner run,
    BackupDocument document,
    String path,
    String sameContentPath,
  ) => run(() {
    final json = backupToJson(document);
    final sameContent = {...json}
      ..remove('createdAt')
      ..remove('appVersion');
    if (document.soundSettings case final sound?) {
      sameContent['soundSettings'] = _withoutConnectionTimes(sound);
    }
    return (
      document: _writeJson(path, json),
      sameContent: _writeJson(sameContentPath, sameContent),
    );
  });

  static Future<({int json, int embeddings, bool isFull})> _appendAnalysis(
    BackgroundRunner run,
    List<BackupSongAnalysis> songs, {
    required String jsonPath,
    required int jsonLength,
    required String embeddingsPath,
    required int embeddingsLength,
    required int maxBytes,
  }) => run(() {
    final start = jsonLength > 0
        ? jsonLength
        : _append(jsonPath, backupAnalysisJsonStart, at: jsonLength);
    final step = encodeAnalysisStep(
      songs,
      jsonLength: start,
      embeddingsLength: embeddingsLength,
      maxBytes: maxBytes,
    );
    return (
      json: _append(jsonPath, step.json, at: start),
      embeddings: _append(embeddingsPath, step.embeddings, at: embeddingsLength),
      isFull: step.isFull,
    );
  });

  static Future<({int json, bool isFull})> _appendChords(
    BackgroundRunner run,
    List<BackupSongChords> songs, {
    required String path,
    required int length,
    required int maxBytes,
  }) => run(() {
    final start = length > 0 ? length : _append(path, backupChordsJsonStart, at: length);
    final step = encodeChordsStep(songs, jsonLength: start, maxBytes: maxBytes);
    return (json: _append(path, step.json, at: start), isFull: step.isFull);
  });

  static Future<String> _hash(BackgroundRunner run, List<_Part> parts) =>
      run(() => _fingerprintOf(parts));

  static Future<int> _zipParts(
    BackgroundRunner run,
    List<_Part> parts,
    String path,
    DateTime modified,
  ) => run(() {
    _writeZip(path, parts, modified);
    // The copy to the backup folder needs the room.
    for (final part in parts) {
      File(part.path).deleteSync();
    }
    return File(path).lengthSync();
  });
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

/// Adds [bytes] to the file at [path], which must hold [at] bytes, and returns its new length.
int _append(String path, List<int> bytes, {required int at}) {
  final file = File(path).openSync(mode: FileMode.append);
  try {
    _checkLength(path, file.lengthSync(), at);
    file.writeFromSync(bytes);
  } finally {
    file.closeSync();
  }
  return at + bytes.length;
}

void _checkLength(String path, int length, int expected) {
  if (length != expected) {
    throw FileSystemException('Holds $length bytes, not the $expected written to it', path);
  }
}

/// Writes [value] as JSON piece by piece, and returns the file's length.
int _writeJson(String path, Object? value) {
  final file = File(path).openSync(mode: FileMode.writeOnly);
  try {
    JsonUtf8Encoder(null, null, _pieceBytes)
        .startChunkedConversion(_FileSink(file))
      ..add(value)
      ..close();
    return file.lengthSync();
  } finally {
    file.closeSync();
  }
}

/// Writes to an open file, which its owner closes.
class _FileSink extends ByteConversionSink {
  _FileSink(this._file);

  final RandomAccessFile _file;

  @override
  void add(List<int> chunk) => _file.writeFromSync(chunk);

  @override
  void addSlice(List<int> chunk, int start, int end, bool isLast) =>
      _file.writeFromSync(chunk, start, end);

  @override
  void close() {}
}

/// SHA-256 over each part's name, length and bytes, so moving bytes between parts changes it.
String _fingerprintOf(List<_Part> parts) {
  late Digest digest;
  final hasher = sha256.startChunkedConversion(
    ChunkedConversionSink<Digest>.withCallback((digests) => digest = digests.single),
  );
  final piece = Uint8List(_pieceBytes);
  for (final part in parts) {
    hasher.add(utf8.encode('${part.name} ${part.length}\n'));
    final file = File(part.path).openSync();
    try {
      _checkLength(part.path, file.lengthSync(), part.length);
      for (var count = file.readIntoSync(piece); count > 0; count = file.readIntoSync(piece)) {
        hasher.add(Uint8List.sublistView(piece, 0, count));
      }
    } finally {
      file.closeSync();
    }
  }
  hasher.close();
  return digest.toString();
}

void _writeZip(String path, List<_Part> parts, DateTime modified) {
  final out = OutputFileStream(path);
  try {
    final zip = ZipEncoder()..startEncode(out, modified: modified);
    for (final part in parts) {
      final source = InputFileStream(part.path);
      try {
        // The zip encoder takes a file that ends early for a whole one.
        _checkLength(part.path, source.length, part.length);
        final entry = ArchiveFile.stream(part.name, source);
        if (!part.isCompressed) entry.compression = CompressionType.none;
        zip.add(entry);
      } finally {
        source.closeSync();
      }
    }
    zip.endEncode();
  } finally {
    out.closeSync();
  }
}
