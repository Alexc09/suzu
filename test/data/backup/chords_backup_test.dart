import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/backup/backup_zip.dart';
import 'package:music_player/data/chords/chord_timeline.dart';
import 'package:music_player/data/chords/chords_repository.dart';
import 'package:music_player/data/chords/song_chords_codec.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/platform/models.dart';

import '../test_kit.dart';
import 'backup_test_kit.dart';

const int _songMs = 200000;

/// The saved chords and picks in a backup (docs/backup-format.md › Chords).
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
    return phone.savedBytes(saved.fileName);
  }

  Future<RestoreOutcome> restoreFile(Uint8List file) async =>
      newPhone.service.restore(await newPhone.service.read(file));

  Future<void> save(BackupPhone phone, SongChordsRow row) =>
      phone.db.into(phone.db.songChordResults).insert(row);

  /// Three songs: one with both models and a pick, one with Fast, one with only a pick.
  Future<void> seedUsual() async {
    final ids = await seedSongs(oldPhone.db, [for (var i = 1; i <= 3; i++) scannedSong(i)]);
    await save(oldPhone, chordsRow(ids[0], ChordModel.fast));
    await save(oldPhone, chordsRow(ids[0], ChordModel.detailed));
    await save(oldPhone, chordsRow(ids[1], ChordModel.fast));
    await oldPhone.db.chordQueries.savePick(ids[0], ChordModel.detailed);
    await oldPhone.db.chordQueries.savePick(ids[2], ChordModel.fast);
    await seedPlaylist(oldPhone.db, 'Road trip', [ids.first]);
  }

  Future<Uint8List> usualBackup() async {
    await seedUsual();
    return backupFileOf(oldPhone);
  }

  Uint8List withChordsFile(Uint8List file, List<int>? Function(Uint8List old) change) {
    final changed = Archive();
    for (final entry in ZipDecoder().decodeBytes(file)) {
      final old = entry.readBytes()!;
      final content = entry.name == backupChordsEntryName ? change(old) : old;
      if (content != null) changed.add(ArchiveFile.bytes(entry.name, content));
    }
    return ZipEncoder().encodeBytes(changed);
  }

  Future<Map<(int, ChordModel), SongChordsRow>> rowsOf(BackupPhone phone) async => {
    for (final row in await phone.db.select(phone.db.songChordResults).get())
      (row.songId, row.model): row,
  };

  Future<Map<int, ChordModel>> picksOf(BackupPhone phone) async => {
    for (final row in await phone.db.select(phone.db.songChordPicks).get()) row.songId: row.model,
  };

  test(
    'the playlists come last, after the chords: an app ended before that shows the old ones',
    () async {
      final file = await usualBackup();
      final ids = await seedSongs(newPhone.db, [for (var i = 1; i <= 3; i++) scannedSong(i)]);
      await seedPlaylist(newPhone.db, 'Old one', [ids.first]);
      final chordCounts = <int>[];
      final changes = newPhone.db
          .tableUpdates(TableUpdateQuery.onTable(newPhone.db.playlists))
          .listen((_) async => chordCounts.add((await rowsOf(newPhone)).length));
      addTearDown(changes.cancel);
      final namesDuringWork = <String>{};
      final service = newPhone.serviceWith(<R>(work) async {
        final playlists = await newPhone.db.select(newPhone.db.playlists).get();
        namesDuringWork.addAll([for (final playlist in playlists) playlist.name]);
        return await work();
      });

      await service.restore(await service.read(file));
      await pumpEventQueue();

      expect(namesDuringWork, {'Old one'}, reason: 'the songs of the chords are matched before');
      expect(chordCounts, isNotEmpty);
      expect(
        chordCounts,
        everyElement(3),
        reason: 'the chords are there when the playlists change',
      );
      final names = await newPhone.db.select(newPhone.db.playlists).map((p) => p.name).get();
      expect(names, ['Road trip']);
    },
  );

  test(
    'chords of both models and the picks come back, through the real background isolate',
    () async {
      await seedUsual();
      await oldPhone.pickFolder();
      // The new phone has other ids for the same files.
      final ids = await seedSongs(newPhone.db, [
        scannedSong(93, fileName: 'song 3.mp3', title: 'Song 3'),
        scannedSong(92, fileName: 'song 2.mp3', title: 'Song 2'),
        scannedSong(91, fileName: 'song 1.mp3', title: 'Song 1'),
      ]);
      final saved = (await oldPhone.serviceWith(Isolate.run).backUpNow()).written;
      final service = newPhone.serviceWith(Isolate.run);

      final outcome = await service.restore(
        await service.read(oldPhone.savedBytes(saved.fileName)),
      );

      expect(await rowsOf(newPhone), {
        (ids[2], ChordModel.fast): chordsRow(ids[2], ChordModel.fast),
        (ids[2], ChordModel.detailed): chordsRow(ids[2], ChordModel.detailed),
        (ids[1], ChordModel.fast): chordsRow(ids[1], ChordModel.fast),
      });
      expect(await picksOf(newPhone), {ids[2]: ChordModel.detailed, ids[0]: ChordModel.fast});
      expect(outcome.addedChordSongs, 2, reason: 'songs, not results');
    },
  );

  test('a song keeps its own chords; a model it lacks is filled in', () async {
    final file = await usualBackup();
    final ids = await seedSongs(newPhone.db, [scannedSong(1)]);
    final own = chordsRow(ids[0], ChordModel.fast, root: 9);
    await save(newPhone, own);

    final outcome = await restoreFile(file);

    expect(await rowsOf(newPhone), {
      (ids[0], ChordModel.fast): own,
      (ids[0], ChordModel.detailed): chordsRow(ids[0], ChordModel.detailed),
    });
    expect(outcome.addedChordSongs, 1);
    expect((await restoreFile(file)).addedChordSongs, 0, reason: 'nothing is missing any more');
  });

  test('chords the app no longer shows do not stand in the way', () async {
    final file = await usualBackup();
    final ids = await seedSongs(newPhone.db, [scannedSong(1), scannedSong(2)]);
    await save(newPhone, chordsRow(ids[0], ChordModel.fast).copyWith(modelVersion: 0));
    await save(newPhone, chordsRow(ids[1], ChordModel.fast).copyWith(songDurationMs: 90000));

    await restoreFile(file);

    final rows = await rowsOf(newPhone);
    expect(rows[(ids[0], ChordModel.fast)], chordsRow(ids[0], ChordModel.fast));
    expect(rows[(ids[1], ChordModel.fast)], chordsRow(ids[1], ChordModel.fast));
  });

  test('a file of another length gets no old chords, even at the same path', () async {
    final file = await usualBackup();
    await seedSongs(newPhone.db, [
      scannedSong(1, durationMs: _songMs - 5000),
      // Near enough to be the same song, too far for its chords.
      scannedSong(2, durationMs: _songMs + 1500),
    ]);

    await restoreFile(file);

    expect(await rowsOf(newPhone), isEmpty);
  });

  test('a song with only chords or a pick is never "not on this phone"', () async {
    final file = await usualBackup();
    await seedSongs(newPhone.db, [scannedSong(1)]);

    final outcome = await restoreFile(file);

    expect(outcome.skips.missingSongs, isEmpty);
    expect(await picksOf(newPhone), hasLength(1));
  });

  test('a backup from before chords leaves chords and picks as they are', () async {
    final file = withEntryChanged(
      withChordsFile(await usualBackup(), (_) => null),
      (json) => json.remove('chordPicks'),
    );
    final ids = await seedSongs(newPhone.db, [scannedSong(1), scannedSong(2)]);
    final own = chordsRow(ids[1], ChordModel.detailed);
    await save(newPhone, own);
    await newPhone.db.chordQueries.savePick(ids[1], ChordModel.detailed);

    await restoreFile(file);

    expect((await rowsOf(newPhone)).values, [own]);
    expect(await picksOf(newPhone), {ids[1]: ChordModel.detailed});
    expect(await newPhone.db.select(newPhone.db.playlists).get(), hasLength(1));
  });

  test('Undo restore brings the picks back and keeps the added chords', () async {
    final file = await usualBackup();
    final ids = await seedSongs(newPhone.db, [for (var i = 1; i <= 3; i++) scannedSong(i)]);
    await newPhone.db.chordQueries.savePick(ids[0], ChordModel.fast);
    await newPhone.db.chordQueries.savePick(ids[1], ChordModel.detailed);
    final service = newPhone.serviceWith(Isolate.run);

    final outcome = await service.restore(await service.read(file));
    expect(await picksOf(newPhone), {ids[0]: ChordModel.detailed, ids[2]: ChordModel.fast});
    await service.undo(outcome);

    expect(await picksOf(newPhone), {ids[0]: ChordModel.fast, ids[1]: ChordModel.detailed});
    expect(await rowsOf(newPhone), hasLength(3));
  });

  test('the copy made before a restore has the chords of this phone', () async {
    final file = await usualBackup();
    final id = (await seedSongs(newPhone.db, [scannedSong(7)])).single;
    await save(newPhone, chordsRow(id, ChordModel.detailed));
    await newPhone.pickFolder();

    await restoreFile(file);

    final copy = (await newPhone.folder.listFiles()).single;
    final document = await newPhone.service.read(newPhone.savedBytes(copy.name));
    expect(document.chords!.songs.single.song.fileName, 'song 7.mp3');
  });

  test('only chords the app would show, of songs that are here, are saved', () async {
    final ids = await seedSongs(oldPhone.db, [for (var i = 1; i <= 5; i++) scannedSong(i)]);
    await save(oldPhone, chordsRow(ids[0], ChordModel.fast));
    await save(oldPhone, chordsRow(ids[1], ChordModel.fast));
    await save(oldPhone, chordsRow(ids[2], ChordModel.fast).copyWith(modelVersion: 0));
    await save(oldPhone, chordsRow(ids[3], ChordModel.fast).copyWith(songDurationMs: 90000));
    await save(oldPhone, chordsRow(ids[4], ChordModel.fast).copyWith(chordsJson: '{"key":'));
    await markMissing(oldPhone.db, [ids[1]]);

    final document = await newPhone.service.read(await backupFileOf(oldPhone));

    expect(document.chords!.songs.single.song.fileName, 'song 1.mp3');
  });

  test('a new backup never holds more than a restore takes', () async {
    const songCount = 2000;
    final small = BackupPhone(tuning: const BackupTuning(maxChordsMegabytes: 1));
    addTearDown(small.close);
    final ids = await seedSongs(small.db, [for (var i = 1; i <= songCount; i++) scannedSong(i)]);
    await small.db.batch(
      (batch) => batch.insertAll(small.db.songChordResults, [
        for (final id in ids) chordsRow(id, ChordModel.fast, chordCount: 20),
      ]),
    );

    final document = await small.service.read(await backupFileOf(small));

    expect(document.chords!.songs.length, inInclusiveRange(500, songCount - 1));
  });

  group('chords that can’t be used are skipped, the rest comes back:', () {
    /// Restores the usual backup with [change]d `chords.json`. The playlist must come back.
    Future<Map<(int, ChordModel), SongChordsRow>> restoredWith(
      List<int> Function(Uint8List old) change,
    ) async {
      final file = withChordsFile(await usualBackup(), change);
      await seedSongs(newPhone.db, [scannedSong(1), scannedSong(2)]);
      await restoreFile(file);
      expect(await newPhone.db.select(newPhone.db.playlists).get(), hasLength(1));
      return rowsOf(newPhone);
    }

    /// Changes the first song's Fast chords: its Detailed ones and the other song still come back.
    Future<void> expectOnlyThatOneSkipped(
      void Function(Map<String, Object?> result, Map<String, Object?> chords) change,
    ) async {
      final rows = await restoredWith((old) {
        final json = jsonDecode(utf8.decode(old)) as Map<String, Object?>;
        final song = (json['songs']! as List).first as Map<String, Object?>;
        final result = (song['results']! as List).cast<Map<String, Object?>>().firstWhere(
          (result) => result['model'] == 'fast',
        );
        change(result, result['chords']! as Map<String, Object?>);
        return utf8.encode(jsonEncode(json));
      });
      expect(rows.keys.map((key) => key.$2), unorderedEquals(ChordModel.values));
      expect(rows.keys.map((key) => key.$1).toSet(), hasLength(2));
    }

    void chordIs(String name, List<Object?> chord) => test(name, () async {
      await expectOnlyThatOneSkipped((_, chords) => (chords['chords']! as List)[1] = chord);
    });

    chordIs('an unknown kind of chord', [2000, 4000, 0, 'H7(99)', null]);
    chordIs('a negative time', [-5, 4000, 0, '', null]);
    chordIs('a huge time', [2000, 9000000000000, 0, '', null]);
    chordIs('an end before the start', [4000, 2000, 0, '', null]);
    chordIs('a time that is no whole number', [2000.5, 4000, 0, '', null]);
    chordIs('a time that is a text', ['NaN', 4000, 0, '', null]);
    chordIs('a root that is no note', [2000, 4000, 12, '', null]);
    chordIs('a bass that is no note', [2000, 4000, 0, '', -1]);
    chordIs('too few values', [2000, 4000]);

    test('a huge beat', () async {
      await expectOnlyThatOneSkipped((_, chords) => chords['beats'] = [0, 9000000000000]);
    });
    test('a key that is no note', () async {
      await expectOnlyThatOneSkipped((_, chords) => chords['key'] = 40);
    });
    test('all chords after the end of the song', () async {
      await expectOnlyThatOneSkipped(
        (_, chords) => chords['chords'] = [
          [_songMs + 1, _songMs + 4000, 0, '', null],
        ],
      );
    });
    test('another version of the model', () async {
      await expectOnlyThatOneSkipped((result, _) => result['modelVersion'] = 99);
    });
    test('a model this version does not know', () async {
      await expectOnlyThatOneSkipped((result, _) => result['model'] = 'cloud');
    });
    test('a date that is none', () async {
      await expectOnlyThatOneSkipped((result, _) => result['analysedAt'] = 'yesterday');
    });

    test('NaN in the file, which is no JSON', () async {
      final rows = await restoredWith(
        (old) => utf8.encode(utf8.decode(old).replaceFirst('"beats":[0,', '"beats":[NaN,')),
      );
      expect(rows, isEmpty);
    });
    test('a file cut short', () async {
      expect(await restoredWith((old) => old.sublist(0, old.length ~/ 2)), isEmpty);
    });
    test('a file that is a list', () async {
      expect(await restoredWith((_) => utf8.encode('[1, 2]')), isEmpty);
    });
    test('entries that are no songs', () async {
      expect(
        await restoredWith(
          (_) => utf8.encode('{"version":1,"songs":[null,3,{},{"song":{},"results":[7]}]}'),
        ),
        isEmpty,
      );
    });
    test('a newer version of the file', () async {
      expect(
        await restoredWith(
          (old) => utf8.encode(utf8.decode(old).replaceFirst('"version":1', '"version":2')),
        ),
        isEmpty,
      );
    });

    test('damaged picks', () async {
      final file = withEntryChanged(
        await usualBackup(),
        (json) => json['chordPicks'] = [
          null,
          'fast',
          {'song': 999, 'model': 'fast'},
          {'song': -1, 'model': 'fast'},
          {'song': 0, 'model': 'cloud'},
          {'song': 0, 'model': 'detailed'},
        ],
      );
      final id = (await seedSongs(newPhone.db, [scannedSong(1)])).single;
      await restoreFile(file);
      expect(await picksOf(newPhone), {id: ChordModel.detailed});
    });
  });

  test('chords after the end alone are no mistake: the view cuts them off', () async {
    final id = (await seedSongs(oldPhone.db, [scannedSong(1)])).single;
    final row = chordsRow(id, ChordModel.fast, chordCount: 200);
    await save(oldPhone, row);
    final file = await backupFileOf(oldPhone);
    final newId = (await seedSongs(newPhone.db, [scannedSong(1)])).single;

    await restoreFile(file);

    final back = (await rowsOf(newPhone))[(newId, ChordModel.fast)]!;
    final chords = songChordsFromJsonText(back.chordsJson, ChordModel.fast)!;
    expect(chords.chords.last.end.inMilliseconds, greaterThan(_songMs));
    final timeline = ChordTimeline.of(chords, const Duration(milliseconds: _songMs))!;
    expect(timeline.items.last.chord.end.inMilliseconds, _songMs);
  });
}

/// The backup with `backup.json` changed.
Uint8List withEntryChanged(Uint8List file, void Function(Map<String, Object?> json) change) {
  final changed = Archive();
  for (final entry in ZipDecoder().decodeBytes(file)) {
    var content = entry.readBytes()!;
    if (entry.name == backupEntryName) {
      final json = jsonDecode(utf8.decode(content)) as Map<String, Object?>;
      change(json);
      content = utf8.encode(jsonEncode(json));
    }
    changed.add(ArchiveFile.bytes(entry.name, content));
  }
  return ZipEncoder().encodeBytes(changed);
}

/// Made-up chords, one every 2 seconds, with beats every half second.
SongChordsRow chordsRow(int songId, ChordModel model, {int root = 0, int chordCount = 4}) =>
    SongChordsRow(
      songId: songId,
      model: model,
      modelVersion: chordModelVersions[model]!,
      songDurationMs: _songMs,
      chordsJson: songChordsToJsonText(
        SongChords(
          model: model,
          keyPitchClass: 7,
          isMinorKey: true,
          beats: [for (var i = 0; i < chordCount * 4; i++) Duration(milliseconds: i * 500)],
          chords: [
            for (var i = 0; i < chordCount; i++)
              SongChord(
                start: Duration(seconds: i * 2),
                end: Duration(seconds: i * 2 + 2),
                rootPitchClass: i == 2 ? null : (root + i * 5) % 12,
                quality: i == 2 ? '' : const ['', 'm7', 'M7(9)'][i % 3],
                bassPitchClass: i == 1 ? 4 : null,
              ),
          ],
        ),
      ),
      analysedAt: DateTime(2026, 3, 4, 5, 6, 7),
    );
