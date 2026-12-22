import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/embedding_codec.dart';
import 'package:music_player/data/queries/backup_queries.dart';

import '../test_kit.dart';
import 'backup_test_kit.dart';

/// The AI results in a backup (docs/backup-format.md › AI results).
void main() {
  late BackupPhone oldPhone;
  late BackupPhone newPhone;

  setUp(() {
    oldPhone = BackupPhone();
    newPhone = BackupPhone();
  });
  tearDown(() async {
    await oldPhone.close();
    await newPhone.close();
  });

  Future<Uint8List> backupFileOf(BackupPhone phone) async {
    await phone.pickFolder();
    final saved = (await phone.service.backUpNow()).written;
    return phone.folder.readFile(saved.fileName);
  }

  Future<RestoreOutcome> restoreFile(Uint8List file) async =>
      newPhone.service.restore(await newPhone.service.read(file));

  /// This backup with some of its files changed; null takes a file out.
  Uint8List withEntries(Uint8List file, Map<String, List<int>? Function(Uint8List old)> changes) {
    final changed = Archive();
    for (final entry in ZipDecoder().decodeBytes(file)) {
      final old = entry.readBytes()!;
      final content = changes.containsKey(entry.name) ? changes[entry.name]!(old) : old;
      if (content != null) changed.add(ArchiveFile.bytes(entry.name, content));
    }
    return ZipEncoder().encodeBytes(changed);
  }

  Uint8List withAnalysisJson(Uint8List file, void Function(Map<String, Object?> json) change) =>
      withEntries(file, {
        backupAnalysisEntryName: (old) {
          final json = jsonDecode(utf8.decode(old)) as Map<String, Object?>;
          change(json);
          return utf8.encode(jsonEncode(json));
        },
      });

  /// Two songs with results, and a playlist of the first.
  Future<Uint8List> twoSongBackup() async {
    final ids = await seedSongs(oldPhone.db, [scannedSong(1), scannedSong(2)]);
    for (final id in ids) {
      await oldPhone.db.into(oldPhone.db.songAnalysis).insert(fullResult(id));
    }
    await seedPlaylist(oldPhone.db, 'Road trip', [ids.first]);
    return backupFileOf(oldPhone);
  }

  test('every column and embedding byte comes back, through the real background isolate', () async {
    final ids = await seedSongs(oldPhone.db, [for (var i = 1; i <= 3; i++) scannedSong(i)]);
    final full = fullResult(ids[0]);
    final bare = bareResult(ids[1]);
    await oldPhone.db.into(oldPhone.db.songAnalysis).insert(full);
    await oldPhone.db.into(oldPhone.db.songAnalysis).insert(bare);
    // The new phone has other ids for the same files.
    final newIds = await seedSongs(newPhone.db, [
      scannedSong(93),
      scannedSong(92, fileName: 'song 2.mp3', title: 'Song 2'),
      scannedSong(91, fileName: 'song 1.mp3', title: 'Song 1'),
    ]);
    await oldPhone.pickFolder();
    final saved = (await oldPhone.serviceWith(Isolate.run).backUpNow()).written;
    final service = newPhone.serviceWith(Isolate.run);

    final outcome = await service.restore(
      await service.read(await oldPhone.folder.readFile(saved.fileName)),
    );

    final rows = {
      for (final r in await newPhone.db.select(newPhone.db.songAnalysis).get()) r.songId: r,
    };
    expect(rows, {
      newIds[2]: full.copyWith(songId: newIds[2]),
      newIds[1]: bare.copyWith(songId: newIds[1]),
    });
    expect(outcome.addedAnalysisMediaStoreIds, unorderedEquals([91, 92]));
    // The player gets the loudness too, by this phone's MediaStore ids; `bare` has none.
    expect(newPhone.sound.measuredLoudness, {91: full.loudnessLufs});
  });

  test(
    'analysis.json has every column of song_analysis (a new column must be added to it)',
    () async {
      final id = (await seedSongs(oldPhone.db, [scannedSong(1)])).single;
      await oldPhone.db.into(oldPhone.db.songAnalysis).insert(fullResult(id));
      final zip = ZipDecoder().decodeBytes(await backupFileOf(oldPhone));
      final json = jsonDecode(utf8.decode(zip.findFile(backupAnalysisEntryName)!.readBytes()!));
      final entry = ((json as Map)['songs'] as List).single as Map<String, Object?>;

      expect(
        {
          for (final key in entry.keys)
            if (key != 'song') key.toLowerCase(),
        },
        {
          for (final column in oldPhone.db.songAnalysis.$columns)
            if (column.name != 'song_id' && column.name != 'embedding')
              column.name.replaceAll('_', ''),
        },
      );
      expect(json['model'], embeddingModel);
      expect(zip.findFile(backupEmbeddingsEntryName)!.size, embeddingBytes);
    },
  );

  test('the model named in a backup is the one the phone runs', () {
    final kotlin = File(
      'android/app/src/main/kotlin/dev/musicplayer/music_player/analysis/EssentiaModels.kt',
    ).readAsStringSync();
    expect(kotlin, contains('EFFNET_FILE = "$embeddingModel.onnx"'));
  });

  test('a song that has results keeps them, and its loudness', () async {
    final file = await twoSongBackup();
    final ids = await seedSongs(newPhone.db, [scannedSong(1), scannedSong(2)]);
    final own = bareResult(ids[0]);
    await newPhone.db.into(newPhone.db.songAnalysis).insert(own);

    final outcome = await restoreFile(file);

    expect(await newPhone.db.analysisQueries.analysisFor(ids[0]), own);
    expect(await newPhone.db.analysisQueries.analysisFor(ids[1]), isNotNull);
    expect(outcome.addedAnalysisMediaStoreIds, [2]);
    expect(newPhone.sound.measuredLoudness.keys, [2]);
  });

  test('a file of another length gets no old results, even at the same path', () async {
    final file = await twoSongBackup();
    final ids = await seedSongs(newPhone.db, [
      scannedSong(1, durationMs: 197000),
      scannedSong(2, durationMs: 201500),
    ]);

    final outcome = await restoreFile(file);

    expect(await newPhone.db.analysisQueries.analysisFor(ids[0]), isNull);
    expect(await newPhone.db.analysisQueries.analysisFor(ids[1]), isNotNull);
    expect(outcome.addedAnalysisMediaStoreIds, hasLength(1));
    // The playlist still finds the trimmed song.
    expect(outcome.skips.isEmpty, isTrue);
  });

  test('of two backup songs found as one, the same path wins over the same title', () async {
    final ids = await seedSongs(oldPhone.db, [
      scannedSong(1, title: 'Twice', relativePath: 'Music/Copy/'),
      scannedSong(2, title: 'Twice'),
    ]);
    await oldPhone.db.into(oldPhone.db.songAnalysis).insert(bareResult(ids[0]));
    await oldPhone.db.into(oldPhone.db.songAnalysis).insert(fullResult(ids[1]));
    final file = await backupFileOf(oldPhone);
    final id = (await seedSongs(newPhone.db, [scannedSong(2, title: 'Twice')])).single;

    final outcome = await restoreFile(file);

    expect(await newPhone.db.analysisQueries.analysisFor(id), fullResult(id));
    expect(outcome.addedAnalysisMediaStoreIds, hasLength(1));
  });

  test('songs with only AI results are never "not on this phone"', () async {
    final file = await twoSongBackup();
    await seedSongs(newPhone.db, [scannedSong(1)]);
    final document = await newPhone.service.read(file);
    expect(document.songs, hasLength(1));
    expect(document.analysis!.songs, hasLength(2));

    final outcome = await newPhone.service.restore(document);

    expect(outcome.skips.missingSongs, isEmpty);
    expect(outcome.addedAnalysisMediaStoreIds, hasLength(1));
  });

  test('Undo restore keeps the AI results and takes back the rest', () async {
    final file = await twoSongBackup();
    final ids = await seedSongs(newPhone.db, [scannedSong(1), scannedSong(2)]);
    // The real isolate, as in the app: it refuses work that holds on to the database.
    final service = newPhone.serviceWith(Isolate.run);
    final outcome = await service.restore(await service.read(file));
    await service.undo(outcome);

    expect(await newPhone.db.select(newPhone.db.playlists).get(), isEmpty);
    expect(await newPhone.db.analysisQueries.analysisFor(ids[1]), isNotNull);
    expect(newPhone.sound.measuredLoudness.keys, unorderedEquals([1, 2]));
  });

  test('only songs whose files are here are counted and saved', () async {
    final ids = await seedSongs(oldPhone.db, [scannedSong(1), scannedSong(2)]);
    for (final id in ids) {
      await oldPhone.db.into(oldPhone.db.songAnalysis).insert(fullResult(id));
    }
    await markMissing(oldPhone.db, [ids[1]]);

    expect((await oldPhone.db.backupCounts()).analysedSongs, 1);
    final document = await newPhone.service.read(await backupFileOf(oldPhone));
    expect(document.analysis!.songs.single.song.fileName, 'song 1.mp3');
  });

  test('when the player can’t take the loudness, no row says it is measured', () async {
    final file = await twoSongBackup();
    await seedSongs(newPhone.db, [scannedSong(1), scannedSong(2)]);
    newPhone.sound.isLoudnessRefused = true;

    final outcome = await restoreFile(file);

    expect(await newPhone.db.select(newPhone.db.songAnalysis).get(), isEmpty);
    expect(outcome.addedAnalysisMediaStoreIds, isEmpty);
    expect(await newPhone.db.select(newPhone.db.playlists).get(), hasLength(1));
  });

  group('AI results that can’t be used leave the rest of the backup as it is:', () {
    /// Restores [change]d two-song backup; the playlist must come back. Returns its results.
    Future<BackupDocument> restoredWithout(Uint8List Function(Uint8List file) change) async {
      final file = change(await twoSongBackup());
      await seedSongs(newPhone.db, [scannedSong(1), scannedSong(2)]);
      final document = await newPhone.service.read(file);
      await newPhone.service.restore(document);
      expect(await newPhone.db.select(newPhone.db.playlists).get(), hasLength(1));
      return document;
    }

    Future<void> expectNoResults(Uint8List Function(Uint8List file) change) async {
      expect((await restoredWithout(change)).analysis, isNull);
      expect(await newPhone.db.select(newPhone.db.songAnalysis).get(), isEmpty);
    }

    test('a backup from before they were included', () async {
      await expectNoResults(
        (file) => withEntries(file, {
          backupAnalysisEntryName: (_) => null,
          backupEmbeddingsEntryName: (_) => null,
        }),
      );
    });

    test('another model', () async {
      await expectNoResults((file) => withAnalysisJson(file, (json) => json['model'] = 'other-1'));
    });

    test('a newer version of the files', () async {
      await expectNoResults((file) => withAnalysisJson(file, (json) => json['version'] = 2));
    });

    test('analysis.json that is not JSON', () async {
      await expectNoResults(
        (file) => withEntries(file, {backupAnalysisEntryName: (old) => old.sublist(0, 100)}),
      );
    });

    test('embeddings.bin that is too short', () async {
      await expectNoResults(
        (file) =>
            withEntries(file, {backupEmbeddingsEntryName: (old) => old.sublist(0, old.length - 4)}),
      );
    });

    test('a byte of embeddings.bin that changed while copying', () async {
      await expectNoResults((file) {
        final embedding = fullResult(1).embedding;
        final at = _indexOf(file, embedding.sublist(0, 64));
        return Uint8List.fromList(file)..[at + 10] ^= 0xFF;
      });
    });

    test('over the size limit', () async {
      final file = await twoSongBackup();
      final zip = ZipDecoder().decodeBytes(file);
      final size =
          zip.findFile(backupAnalysisEntryName)!.size +
          zip.findFile(backupEmbeddingsEntryName)!.size;
      BackupDocument read(int maxAnalysisBytes) => decodeBackupZip(
        file,
        maxJsonBytes: 1 << 20,
        maxAnalysisBytes: maxAnalysisBytes,
        maxChordsBytes: 1 << 20,
      );
      expect(read(size).analysis!.songs, hasLength(2));
      expect(read(size - 1).analysis, isNull);
      expect(read(size - 1).playlists, hasLength(1));
    });

    test('one broken song is skipped, the other comes back', () async {
      final document = await restoredWithout(
        (file) => withEntries(file, {
          backupEmbeddingsEntryName: (old) {
            final changed = Uint8List.fromList(old);
            ByteData.sublistView(changed).setFloat32(40, double.nan, Endian.little);
            return changed;
          },
        }),
      );
      expect(document.analysis!.songs.single.song.fileName, 'song 2.mp3');
    });

    test('a song from a source this version does not know is skipped', () async {
      final document = await restoredWithout(
        (file) => withAnalysisJson(
          file,
          (json) => ((json['songs']! as List).first as Map)['source'] = 'cloud',
        ),
      );
      expect(document.analysis!.songs.single.song.fileName, 'song 2.mp3');
    });
  });

  test('a new backup never holds more than a restore takes', () async {
    const songCount = 200;
    final small = BackupPhone(tuning: const BackupTuning(maxAnalysisMegabytes: 1));
    addTearDown(small.close);
    final ids = await seedSongs(small.db, [for (var i = 1; i <= songCount; i++) scannedSong(i)]);
    await small.db.batch(
      (batch) => batch.insertAll(small.db.songAnalysis, [for (final id in ids) fullResult(id)]),
    );

    final document = await small.service.read(await backupFileOf(small));

    expect(document.analysis!.songs.length, inInclusiveRange(150, songCount - 1));
  });

  test('a made-up tempo and key in an older backup do not come back', () async {
    for (final phone in [oldPhone, newPhone]) {
      await seedSongs(phone.db, [scannedSong(1), scannedSong(2)]);
    }
    final ids = [for (final song in await oldPhone.db.select(oldPhone.db.songs).get()) song.id];
    final silent = fullResult(ids[0]).copyWith(
      bpm: const Value(738.277),
      musicalKey: const Value('A minor'),
      keyStrength: const Value(0),
      loudnessLufs: const Value(null),
    );
    final normal = fullResult(ids[1]);
    for (final row in [silent, normal]) {
      await oldPhone.db.into(oldPhone.db.songAnalysis).insert(row);
    }

    await restoreFile(await backupFileOf(oldPhone));

    final restored = await newPhone.db.select(newPhone.db.songAnalysis).get();
    expect((restored[0].bpm, restored[0].musicalKey), (null, null));
    expect((restored[1].bpm, restored[1].musicalKey), (normal.bpm, normal.musicalKey));
  });

  test('a result with an infinite value does not stop the backup', () async {
    final ids = await seedSongs(oldPhone.db, [scannedSong(1), scannedSong(2)]);
    await oldPhone.db
        .into(oldPhone.db.songAnalysis)
        .insert(fullResult(ids[0]).copyWith(bpm: const Value(double.infinity)));
    await oldPhone.db.into(oldPhone.db.songAnalysis).insert(fullResult(ids[1]));

    final document = await newPhone.service.read(await backupFileOf(oldPhone));

    expect(document.analysis!.songs.single.song.fileName, 'song 2.mp3');
  });
}

int _indexOf(Uint8List bytes, Uint8List part) {
  for (var at = 0; at <= bytes.length - part.length; at++) {
    var same = 0;
    while (same < part.length && bytes[at + same] == part[same]) {
      same++;
    }
    if (same == part.length) return at;
  }
  throw StateError('not found');
}
