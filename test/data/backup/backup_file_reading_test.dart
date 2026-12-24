import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_chords.dart';
import 'package:music_player/data/backup/backup_chords_codec.dart';
import 'package:music_player/data/backup/backup_codec.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_file_exception.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/logic/embedding_codec.dart';

import 'backup_test_kit.dart';
import 'old_backup_library.dart';

const _limit = 1 << 30;

BackupDocument _read(String path) =>
    decodeBackupFile(path, maxJsonBytes: _limit, maxAnalysisBytes: _limit, maxChordsBytes: _limit);

/// Reading a backup from its file, a piece at a time (what a restore does with the result is in
/// backup_service_test.dart, analysis_backup_test.dart and chords_backup_test.dart).
void main() {
  late Directory folder;
  late Uint8List backup;
  late Archive entries;
  setUp(() {
    folder = temporaryFolderOfTest();
    backup = File(oldBackupPath).readAsBytesSync();
    entries = ZipDecoder().decodeBytes(backup);
  });

  String fileOf(List<int> bytes) =>
      (File('${folder.path}/backup.zip')..writeAsBytesSync(bytes)).path;

  /// The backup with one byte in the middle of [entryName]'s stored bytes changed.
  Uint8List damagedIn(String entryName) {
    final bytes = Uint8List.fromList(backup);
    final name = latin1.encode(entryName);
    // The first place a name stands is just before its file's bytes.
    final start = Iterable<int>.generate(bytes.length).firstWhere(
      (at) => Iterable<int>.generate(name.length).every((i) => bytes[at + i] == name[i]),
    );
    bytes[start + name.length + 200] ^= 0x10;
    return bytes;
  }

  test('gives every song its own embedding, and all the rest, also in a real isolate', () async {
    final phone = BackupPhone();
    addTearDown(phone.close);
    final document = await phone.serviceWith(Isolate.run).readFile(oldBackupPath);

    final json = jsonDecode(utf8.decode(entries.findFile(backupEntryName)!.readBytes()!));
    expect(backupToJson(document), backupToJson(backupFromJson(json)));
    final all = entries.findFile(backupEmbeddingsEntryName)!.readBytes()!;
    final songs = document.analysis!.songs;
    expect(songs, hasLength(260));
    for (final (place, song) in songs.indexed) {
      final start = place * embeddingBytes;
      expect(song.result.embedding, all.sublist(start, start + embeddingBytes), reason: '$place');
      expect(song.result.embedding.buffer.lengthInBytes, embeddingBytes);
    }
    final chords = utf8.decode(entries.findFile(backupChordsEntryName)!.readBytes()!);
    List<Object> chordsOf(BackupChords chords) => [
      for (final song in chords.songs) [song.song.path, ...song.results],
    ];
    expect(chordsOf(document.chords!), chordsOf(backupChordsFromJson(jsonDecode(chords))!));
  });

  test('a changed byte costs only the part it is in', () {
    final noEmbeddings = _read(fileOf(damagedIn(backupEmbeddingsEntryName)));
    expect(noEmbeddings.analysis, isNull);
    expect(noEmbeddings.chords, isNotNull);

    final noChords = _read(fileOf(damagedIn(backupChordsEntryName)));
    expect(noChords.chords, isNull);
    expect(noChords.analysis, isNotNull);
  });

  test('a file cut off anywhere is damaged, and one of a few bytes is no backup', () {
    BackupFileProblem? problemOf(int length) {
      try {
        _read(fileOf(backup.sublist(0, length)));
        return null;
      } on BackupFileException catch (e) {
        return e.problem;
      }
    }

    for (final length in [4, 100, backup.length ~/ 2, backup.length - 1]) {
      expect(problemOf(length), BackupFileProblem.damaged, reason: '$length bytes');
    }
    expect(problemOf(0), BackupFileProblem.notABackup);
    expect(problemOf(3), BackupFileProblem.notABackup);
  });

  /// A zip of [files] and a link that unpacks to [linkBytes], and where its line starts in the list
  /// at the end of the zip.
  ({Uint8List zip, int linkLine}) withLink(Iterable<ArchiveFile> files, int linkBytes) {
    final archive = Archive();
    for (final entry in files) {
      archive.add(ArchiveFile.bytes(entry.name, entry.readBytes()!));
    }
    archive.add(ArchiveFile.bytes('link', utf8.encode(' ' * linkBytes))..mode = 0xA1FF);
    final made = ZipEncoder().encodeBytes(archive);
    // The name comes after the 46 bytes of the line. Byte 5 says "made on Unix".
    final name = latin1.encode('link');
    final line =
        Iterable<int>.generate(made.length - name.length).lastWhere(
          (at) => Iterable<int>.generate(name.length).every((i) => made[at + i] == name[i]),
        ) -
        46;
    made[line + 5] = 3;
    return (zip: made, linkLine: line);
  }

  test('a zip with a link is refused before the link is unpacked', () {
    const linkBytes = 4000000;
    final (zip: made, linkLine: line) = withLink(entries, linkBytes);

    // What the package does with it: if this fails after an update, the check may not be needed.
    final opened = ZipDecoder().decodeBytes(made, verify: true);
    expect(opened.findFile('link')!.symbolicLink, hasLength(linkBytes));

    expect(
      () => _read(fileOf(made)),
      throwsA(
        isA<BackupFileException>()
            .having((e) => e.problem, 'problem', BackupFileProblem.damaged)
            .having((e) => e.message, 'message', 'zip: holds a link'),
      ),
    );
    // Nor is it unpacked: a wrong checksum of the link would be found by unpacking it.
    made[line + 16] ^= 0xFF;
    expect(
      () => _read(fileOf(made)),
      throwsA(isA<BackupFileException>().having((e) => e.message, 'message', 'zip: holds a link')),
    );
    made[line + 5] = 0;
    expect(_read(fileOf(made)).songs, isNotEmpty, reason: 'the same zip without a link');

    // Any other zip with a link is still no backup, not a damaged one.
    expect(
      () => _read(
        fileOf(
          withLink([
            ArchiveFile.bytes('photo.jpg', [1]),
          ], 10).zip,
        ),
      ),
      throwsA(
        isA<BackupFileException>().having(
          (e) => e.problem,
          'problem',
          BackupFileProblem.notABackup,
        ),
      ),
    );
  });

  test('an entry that unpacks to more than the zip says is not unpacked any further', () {
    // Read on, it would be bad JSON, some 200 KB after the size the zip says.
    final content = utf8.encode('${' ' * 200000}no JSON');
    final made = ZipEncoder().encodeBytes(
      Archive()..add(ArchiveFile.bytes(backupEntryName, content)),
    );
    // The size in the list at the end of the zip, which the limits are checked against.
    final data = ByteData.sublistView(made);
    final sizeAt = Iterable<int>.generate(
      made.length - 4,
    ).lastWhere((at) => data.getUint32(at, Endian.little) == content.length);
    data.setUint32(sizeAt, 10, Endian.little);
    expect(
      () => decodeBackupFile(
        fileOf(made),
        maxJsonBytes: 100,
        maxAnalysisBytes: 100,
        maxChordsBytes: 100,
      ),
      throwsA(
        isA<BackupFileException>()
            .having((e) => e.problem, 'problem', BackupFileProblem.damaged)
            .having((e) => e.message, 'message', startsWith('entry:')),
      ),
    );
  });

  test('a good backup.json over the limit is refused, and one of just the limit is read', () {
    final size = entries.findFile(backupEntryName)!.size;
    BackupDocument readAtMost(int maxJsonBytes) => decodeBackupFile(
      oldBackupPath,
      maxJsonBytes: maxJsonBytes,
      maxAnalysisBytes: _limit,
      maxChordsBytes: _limit,
    );
    expect(readAtMost(size).songs, isNotEmpty);
    expect(
      () => readAtMost(size - 1),
      throwsA(
        isA<BackupFileException>().having((e) => e.problem, 'problem', BackupFileProblem.damaged),
      ),
    );
  });

  test('a file that is gone is not called damaged', () {
    expect(() => _read('${folder.path}/gone.zip'), throwsA(isA<FileSystemException>()));
  });
}
