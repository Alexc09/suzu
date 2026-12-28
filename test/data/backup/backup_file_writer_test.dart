import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:collection/collection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_chords_codec.dart';
import 'package:music_player/data/backup/backup_file_writer.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/embedding_codec.dart';
import 'package:music_player/data/playlist_import/playlist_importer.dart' show BackgroundRunner;
import 'package:music_player/data/queries/backup_analysis_queries.dart';
import 'package:music_player/data/queries/backup_chords_queries.dart';
import 'package:music_player/platform/backup_folder_service.dart';

import '../test_kit.dart';
import 'backup_test_kit.dart';
import 'old_backup_library.dart';

/// The files of the zip [bytes], in order.
Map<String, Uint8List> _entriesOf(List<int> bytes) => {
  for (final file in ZipDecoder().decodeBytes(bytes, verify: true)) file.name: file.readBytes()!,
};

/// A phone with [seedOldBackupLibrary] and a picked folder.
Future<BackupPhone> _oldPhone({BackupTuning tuning = const BackupTuning()}) async {
  final phone = BackupPhone(settings: oldBackupSettings, tuning: tuning);
  addTearDown(phone.close);
  await seedOldBackupLibrary(phone);
  await phone.pickFolder();
  return phone;
}

Map<String, List<int>> _filesOf(BackupPhone phone) => {
  for (final MapEntry(:key, :value)
      in (phone.folderFiles.filesByFolder[phone.folderUri] ?? const {}).entries)
    key: value.bytes,
};

/// What the code that put the whole zip together in memory saved of [seedOldBackupLibrary] at a
/// limit in bytes: how many songs, and the length of the JSON file. The limits are the last one too
/// small for a song and the first one it fits in, and whole megabytes.
const Map<int, (int, int)> _oldAnalysisByLimit = {
  0: (0, 0),
  6091: (0, 0),
  6092: (1, 972),
  11668: (1, 972),
  11669: (2, 1429),
  1024 * 1024: (180, 124035),
  1446786: (248, 170989),
  1446787: (249, 171907),
  1452369: (249, 171907),
  1452370: (250, 172370),
  1510474: (259, 178812),
  1510475: (260, 179275),
  2 * 1024 * 1024: (260, 179275),
};
const Map<int, (int, int)> _oldChordsByLimit = {
  0: (0, 0),
  654: (0, 0),
  655: (1, 655),
  1286: (1, 655),
  1287: (2, 1287),
  63698: (99, 63059),
  63699: (100, 63699),
  82208: (128, 81571),
  82209: (129, 82209),
  1024 * 1024: (129, 82209),
};

/// The songs of [steps] again, [size] at a time.
Stream<List<T>> _inSteps<T>(Stream<List<T>> steps, int size) async* {
  final songs = [await for (final step in steps) ...step];
  yield* Stream.fromIterable(songs.slices(size));
}

/// Runs work in place, after [before] got the temporary folder the backup is put together in and
/// the number of the piece of work (0, 1, …).
BackgroundRunner _runnerThat(
  BackupPhone phone,
  void Function(Directory folder, int number) before,
) {
  var number = 0;
  return <R>(work) async {
    before(phone.temporaryFolder.listSync().whereType<Directory>().single, number++);
    return await work();
  };
}

/// Every file a backup of [seedOldBackupLibrary] writes, in order.
const List<String> _temporaryFiles = [
  backupAnalysisEntryName,
  backupEmbeddingsEntryName,
  backupChordsEntryName,
  backupEntryName,
  'same-content.json',
  'backup.zip',
];

/// Real files, on a phone that has [room] bytes left for the file called [name]: as Android does, it
/// writes what still fits and then fails.
final class _PhoneThatGetsFull extends IOOverrides {
  _PhoneThatGetsFull({this.name, this.room = 0});

  final String? name;
  final int room;

  /// The bytes written to each file, in the order the files were first written.
  final Map<String, int> writtenByName = {};

  @override
  File createFile(String path) => _LimitedFile(super.createFile(path), this);

  void write(RandomAccessFile file, List<int> bytes) {
    final fileName = file.path.split('/').last;
    final written = writtenByName[fileName] ?? 0;
    final fits = fileName == name ? min(bytes.length, room - written) : bytes.length;
    file.writeFromSync(bytes, 0, fits);
    writtenByName[fileName] = written + fits;
    if (fits < bytes.length) {
      throw FileSystemException(
        'writeFrom failed',
        file.path,
        const OSError('No space left on device', 28),
      );
    }
  }
}

/// Only what a backup uses of a file.
class _LimitedFile implements File {
  _LimitedFile(this._file, this._phone);

  final File _file;
  final _PhoneThatGetsFull _phone;

  @override
  String get path => _file.path;

  @override
  void createSync({bool recursive = false, bool exclusive = false}) =>
      _file.createSync(recursive: recursive, exclusive: exclusive);

  @override
  RandomAccessFile openSync({FileMode mode = FileMode.read}) =>
      _LimitedOpenFile(_file.openSync(mode: mode), _phone);

  @override
  int lengthSync() => _file.lengthSync();

  @override
  Uint8List readAsBytesSync() => _file.readAsBytesSync();

  @override
  void deleteSync({bool recursive = false}) => _file.deleteSync(recursive: recursive);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LimitedOpenFile implements RandomAccessFile {
  _LimitedOpenFile(this._file, this._phone);

  final RandomAccessFile _file;
  final _PhoneThatGetsFull _phone;

  @override
  String get path => _file.path;

  @override
  void writeFromSync(List<int> buffer, [int start = 0, int? end]) =>
      _phone.write(_file, buffer.sublist(start, end));

  @override
  int readIntoSync(List<int> buffer, [int start = 0, int? end]) =>
      _file.readIntoSync(buffer, start, end);

  @override
  void setPositionSync(int position) => _file.setPositionSync(position);

  @override
  int lengthSync() => _file.lengthSync();

  @override
  void closeSync() => _file.closeSync();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _isWriteFailure = isA<BackupFolderException>().having(
  (e) => e.failure,
  'failure',
  BackupFolderFailure.writeFailed,
);

void main() {
  group('a backup written in steps', () {
    test('holds the same files, byte for byte, as one made in memory', () async {
      final phone = await _oldPhone();
      // The one that made the old file.
      final old = _entriesOf(File(oldBackupPath).readAsBytesSync());
      // Notes on songs came later.
      old[backupEntryName] = utf8.encode(
        utf8
            .decode(old[backupEntryName]!)
            .replaceFirst('"playEvents":', '"notes":[],"playEvents":'),
      );

      await phone.serviceWith(Isolate.run).backUpNow();

      final made = _entriesOf(_filesOf(phone).values.single);
      expect(made.keys, old.keys);
      for (final MapEntry(key: name, value: bytes) in old.entries) {
        expect(made[name]!.length, bytes.length, reason: name);
        // Not `equals` on the lists: its message for 1.3 MB takes minutes.
        expect(_firstDifference(made[name]!, bytes), isNull, reason: name);
      }
      expect((await phone.backupSettings.readLastSaved())!.fingerprint, oldBackupFingerprint);
      expect(phone.temporaryFolder.listSync(), isEmpty);
    });

    test('stops at the size limits, and a restore reads what it saved', () async {
      final phone = await _oldPhone(
        tuning: const BackupTuning(maxAnalysisMegabytes: 1, maxChordsMegabytes: 0),
      );

      final saved = (await phone.service.backUpNow()).written;

      final made = _entriesOf(_filesOf(phone)[saved.fileName]!);
      expect(made.keys, [backupEntryName, backupAnalysisEntryName, backupEmbeddingsEntryName]);
      final (songs, jsonBytes) = _oldAnalysisByLimit[1024 * 1024]!;
      expect(made[backupEmbeddingsEntryName], hasLength(songs * embeddingBytes));
      expect(made[backupAnalysisEntryName], hasLength(jsonBytes));
      final document = await phone.service.read(
        phone.folderFiles.filesByFolder[phone.folderUri]![saved.fileName]!.bytes,
      );
      expect(document.analysis!.songs, hasLength(songs));
    });

    for (final stepSize in [1, 7, 250]) {
      test('stops at the same song as one made in memory, $stepSize songs a step', () async {
        final phone = await _oldPhone();

        /// The files of a zip with only what [add] adds.
        Future<Map<String, Uint8List>> made(Future<bool> Function(BackupFileWriter) add) async {
          final folder = phone.temporaryFolder.createTempSync();
          final writer = BackupFileWriter(folder, <R>(work) async => await work());
          await add(writer);
          final zip = await writer.zip(modified: DateTime(2026));
          return _entriesOf(File(zip.path).readAsBytesSync());
        }

        for (final MapEntry(key: maxBytes, value: (songs, jsonBytes))
            in _oldAnalysisByLimit.entries) {
          final files = await made(
            (writer) => writer.addAnalysis(
              _inSteps(phone.db.readBackupAnalysis(maxSongs: maxBytes ~/ embeddingBytes), stepSize),
              maxBytes: maxBytes,
            ),
          );
          final json = files[backupAnalysisEntryName] ?? const [];
          final embeddings = files[backupEmbeddingsEntryName] ?? const [];
          expect(
            (embeddings.length ~/ embeddingBytes, json.length),
            (songs, jsonBytes),
            reason: 'AI results, at most $maxBytes bytes',
          );
        }
        for (final MapEntry(key: maxBytes, value: (songs, jsonBytes))
            in _oldChordsByLimit.entries) {
          final files = await made(
            (writer) => writer.addChords(
              _inSteps(phone.db.readBackupChords(maxBytes: maxBytes), stepSize),
              maxBytes: maxBytes,
            ),
          );
          final json = files[backupChordsEntryName];
          expect(
            (
              json == null ? 0 : backupChordsFromJson(jsonDecode(utf8.decode(json)))!.songs.length,
              json?.length ?? 0,
            ),
            (songs, jsonBytes),
            reason: 'chords, at most $maxBytes bytes',
          );
        }
      });
    }
  });

  test('a backup made in memory restores to the same data', () async {
    final old = await _oldPhone();
    final phone = BackupPhone();
    addTearDown(phone.close);
    await seedSongs(phone.db, [
      for (final song in await old.db.select(old.db.songs).get())
        scannedSong(song.id, title: song.title, album: song.album),
    ]);

    await phone.service.restore(await phone.service.read(File(oldBackupPath).readAsBytesSync()));

    expect(await userDataOf(phone.db), await userDataOf(old.db));
    expect(await phone.keyValues.readAll(), containsPair('themeMode', 'dark'));
    expect(await phone.keyValues.readAll(), containsPair('lyrics.onlineLookup', true));
    // Not in the file: the missing song (11), the broken results (8), the damaged chords (9).
    Future<List<SongAnalysisRow>> analysis(AppDatabase db) async => [
      for (final row in await db.select(db.songAnalysis).get())
        if (row.songId != 11 && row.songId != 8) row,
    ];
    final restored = await analysis(phone.db);
    expect(restored, hasLength(260));
    expect(restored, await analysis(old.db));
    Future<Set<SongChordsRow>> chords(AppDatabase db) async => {
      for (final row in await db.select(db.songChordResults).get())
        if (row.songId != 11 && row.songId != 9) row,
    };
    expect(await chords(phone.db), hasLength(258));
    expect(await chords(phone.db), await chords(old.db));
  });

  test('nothing changed: no zip is made', () async {
    final phone = await _oldPhone();
    await phone.service.backUpNow();
    final before = _filesOf(phone);

    final attempt = await phone
        .serviceWith(
          _runnerThat(
            phone,
            (folder, _) => expect(File('${folder.path}/backup.zip').existsSync(), isFalse),
          ),
        )
        .backUpNow();

    expect(attempt, isA<BackupSkipped>());
    expect(_filesOf(phone).keys, before.keys);
    expect(phone.temporaryFolder.listSync(), isEmpty);
  });

  group('a backup that fails midway leaves no file, and the older ones as they were:', () {
    /// Expects [service] to fail to back up [phone], which has an older backup.
    Future<void> expectNoBackup(BackupPhone phone, BackupService service, {String? reason}) async {
      final before = _filesOf(phone);
      final lastSaved = await phone.backupSettings.readLastSaved();
      await expectLater(service.backUpNow(), throwsA(_isWriteFailure), reason: reason);
      expect(_filesOf(phone), before, reason: reason);
      expect(await phone.backupSettings.readLastSaved(), lastSaved, reason: reason);
      expect(phone.temporaryFolder.listSync(), isEmpty, reason: reason);
    }

    Future<BackupPhone> phoneWithOlderBackup() async {
      final phone = await _oldPhone();
      phone.folderFiles.addFile(phone.folderUri, 'backup-2026-01-02-0304.zip', [1, 2, 3]);
      return phone;
    }

    for (final name in _temporaryFiles) {
      test('$name can’t be written', () async {
        final phone = await phoneWithOlderBackup();
        // A folder in its place can't be opened as a file, as a file on a full phone can't.
        void block(Directory folder, int _) => Directory('${folder.path}/$name').createSync();

        await expectNoBackup(phone, phone.serviceWith(_runnerThat(phone, block)));
      });
    }

    test('the phone gets full in the middle of any of its files', () async {
      final phone = await phoneWithOlderBackup();
      final roomy = await _oldPhone();
      final whole = _PhoneThatGetsFull();
      await IOOverrides.runWithIOOverrides(roomy.service.backUpNow, whole);
      expect(whole.writtenByName.keys, _temporaryFiles);

      for (final MapEntry(key: name, value: length) in whole.writtenByName.entries) {
        final full = _PhoneThatGetsFull(name: name, room: length ~/ 2);
        await IOOverrides.runWithIOOverrides(
          () => expectNoBackup(phone, phone.service, reason: name),
          full,
        );
        // Half of it was on the phone when the backup ended.
        expect(full.writtenByName[name], length ~/ 2, reason: name);
        expect(full.writtenByName.keys.last, name);
      }
    });

    test('the temporary files are cut or cleared between any two steps', () async {
      final phone = await phoneWithOlderBackup();
      // Two steps of AI results, one or two of chords, the document, the fingerprint, the zip.
      var workCount = 0;
      final counted = await _oldPhone();
      await counted.serviceWith(_runnerThat(counted, (_, _) => workCount++)).backUpNow();
      final deletion = workCount - 1;
      expect(deletion, greaterThanOrEqualTo(6));

      for (var step = 1; step < deletion; step++) {
        for (final isCleared in [true, false]) {
          await expectNoBackup(
            phone,
            phone.serviceWith(
              _runnerThat(phone, (folder, number) {
                if (number != step) return;
                for (final file in folder.listSync().whereType<File>()) {
                  if (isCleared) {
                    file.deleteSync();
                  } else {
                    final bytes = file.readAsBytesSync();
                    file.writeAsBytesSync(bytes.sublist(0, bytes.length - 1));
                  }
                }
              }),
            ),
            reason: 'step $step, ${isCleared ? 'cleared' : 'cut'}',
          );
        }
      }
    });

    test('the copy to the folder', () async {
      final phone = await phoneWithOlderBackup();
      phone.folderFiles.nextWriteFailure = const BackupFolderException(
        BackupFolderFailure.writeFailed,
        'full',
      );

      await expectNoBackup(phone, phone.service);
    });
  });

  test('a phone too full for the copy before a restore still restores', () async {
    final phone = await _oldPhone();
    final backup = await phone.service.read(File(oldBackupPath).readAsBytesSync());
    phone.temporaryFolder.deleteSync();

    final outcome = await phone.service.restore(backup);

    expect(outcome.restored, backup);
    expect(_filesOf(phone), isEmpty);
  });

  test('the files of a backup that Android ended go; those of one still running stay', () async {
    final phone = await _oldPhone();
    Directory folder(String name) => Directory('${phone.temporaryFolder.path}/$name')..createSync();
    final ended = folder('library-backup-${pid + 1}-abc');
    File('${ended.path}/embeddings.bin').writeAsBytesSync([1]);
    final running = folder('library-backup-$pid-abc');
    final other = folder('tag-backup-abc');

    await phone.service.deleteLeftovers();

    expect(ended.existsSync(), isFalse);
    expect(running.existsSync(), isTrue);
    expect(other.existsSync(), isTrue);
  });

  test('a backup first deletes the files of one that Android ended', () async {
    final phone = await _oldPhone();
    final ended = Directory('${phone.temporaryFolder.path}/library-backup-${pid + 1}-abc')
      ..createSync();

    await phone.service.backUpNow();

    expect(ended.existsSync(), isFalse);
  });
}

int? _firstDifference(List<int> a, List<int> b) {
  for (var i = 0; i < b.length; i++) {
    if (a[i] != b[i]) return i;
  }
  return null;
}
