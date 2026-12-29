import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/song_restore_result.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/data/settings/unticked_folders_store.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../features/library_scan/scan_test_kit.dart';
import 'backup_test_kit.dart';
import 'song_restore_kit.dart';

Matcher _notFinished(RestoreNotFinishedReason reason) =>
    isA<RestoreNotFinished>().having((end) => end.reason, 'reason', reason);

const _reasons = {
  Step.unfinished: RestoreNotFinishedReason.backupUnreadable,
  Step.secondPiece: RestoreNotFinishedReason.backupUnreadable,
  Step.readFile: RestoreNotFinishedReason.backupUnreadable,
  Step.switchOn: RestoreNotFinishedReason.scanFailed,
  Step.scan: RestoreNotFinishedReason.scanFailed,
  Step.sound: RestoreNotFinishedReason.notSaved,
};

List<String> _missingTitles(FinishedRestore end) => [
  for (final song in (end as RestoreMissesSongs).songs) song.name.title,
];

Future<SongRestoreResult> _done(Future<FinishedRestore> finish) async =>
    (await finish as RestoreDone).result;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('songs back, folders on, then playlists, hearts, notes and settings; Undo takes only the '
      'data back', () async {
    final phone = await RestorePhone.create();
    await phone.bringSongsBack();
    await phone.expectNothingReplaced();

    final result = await _done(phone.restores.finish());
    await phone.expectAllRestored();
    expect((result.added, result.hereAlready, result.leftOut.length), (3, 0, 500));
    expect(result.leftOut.first.reason, LeftOutReason.damaged);
    expect(result.leftOut.first.name.title, '0.mp3', reason: 'the backup knows no title');
    expect([for (final song in result.movedToMusic) song.title], [backupOutside.title]);
    expect(await phone.restores.unfinished(), isNull);
    expect(await phone.restores.finish(), isA<NothingToFinish>());

    // The rule "folder is Songs/" finds the song where it is now.
    final smart = await phone.db.select(phone.db.smartPlaylists).get();
    expect(
      smartRulesFromJsonText(smart.single.rulesJson).single.values,
      containsAll(['Songs/', 'Music/Songs/']),
    );

    await phone.restores.undo(result);
    expect(await phone.userData(), phone.before);
    expect(phone.setting, 'new phone');
    expect((await phone.db.select(phone.db.songs).get()).where((s) => !s.isMissing), hasLength(4));
    expect(phone.library.songs, hasLength(4));
  });

  group('every step', () {
    for (final step in Step.values) {
      final isDataIn = step == Step.forgetUnfinished;

      test('$step fails: all old or all new, and trying again gives all', () async {
        final phone = await RestorePhone.create();
        await phone.bringSongsBack();
        final end = await phone.finishFailingAt(step);
        if (isDataIn) {
          expect(end, isA<RestoreDone>());
          await phone.expectAllRestored();
          expect(
            await phone.restores.unfinished(),
            isNull,
            reason: 'not offered again in this run',
          );
          phone.startApp();
        } else {
          expect(end, _notFinished(_reasons[step]!));
          await phone.expectNothingReplaced();
        }
        await _done(phone.restores.finish());
        await phone.expectAllRestored();
        expect(await phone.restores.unfinished(), isNull);
      });

      test('the app ends at $step: all old or all new, and its next run gives all', () async {
        final phone = await RestorePhone.create();
        await phone.bringSongsBack();
        await phone.endAppAt(step);
        if (isDataIn) {
          await phone.expectAllRestored();
          expect(await phone.restores.unfinished(), isNotNull);
        } else {
          await phone.expectNothingReplaced();
        }
        await _done(phone.restores.finish());
        await phone.expectAllRestored();
        expect(await phone.restores.unfinished(), isNull);
      });
    }

    test('a phone that gets full while the tables are written keeps everything old', () async {
      final phone = await RestorePhone.create();
      await phone.bringSongsBack();
      phone.settings.isFullAtRestore = true;
      expect(await phone.restores.finish(), _notFinished(RestoreNotFinishedReason.notSaved));
      await phone.expectNothingReplaced();
      await _done(phone.restores.finish());
      await phone.expectAllRestored();
    });
  });

  group('songs that the library does not find', () {
    test('Android lists one late: the third scan has it', () async {
      final phone = await RestorePhone.create();
      await phone.bringSongsBack(records: [backupPop, movedOutside]);
      phone.beforeScan = (scan) {
        // The second scan has read the list of folders already.
        if (scan == 2) phone.library.songs = [...phone.library.songs, backupRock];
      };
      await _done(phone.restores.finish());
      expect(phone.scanCount, 3);
      await phone.expectAllRestored();
    });

    test(
      'never: nothing is replaced, the songs are named; going on needs the yes for them',
      () async {
        final phone = await RestorePhone.create();
        await phone.bringSongsBack(records: [backupPop, movedOutside]);
        final end = await phone.restores.finish();
        expect(phone.scanCount, 4);
        expect(_missingTitles(end), [backupRock.title]);
        await phone.expectNothingReplaced();
        expect(await phone.restores.finish(), isA<RestoreMissesSongs>(), reason: 'never by itself');
        await phone.expectNothingReplaced();

        final result = await _done(phone.restores.finish(without: end as RestoreMissesSongs));
        expect((result.added, result.leftOut.length), (2, 501));
        expect(result.leftOut.last.reason, LeftOutReason.notFound);
        expect(result.leftOut.last.name.title, backupRock.title);
        expect(phone.setting, 'old phone');
        expect(await phone.restores.unfinished(), isNull);
      },
    );

    test('another song goes missing after the yes: it stops again and names both', () async {
      final phone = await RestorePhone.create();
      await phone.bringSongsBack(records: [backupPop, movedOutside]);
      final end = await phone.restores.finish() as RestoreMissesSongs;
      phone.library.songs = [ownSong, movedOutside];
      final again = await phone.restores.finish(without: end);
      expect(_missingTitles(again), [backupPop.title, backupRock.title]);
      await phone.expectNothingReplaced();
    });

    test('a yes for an earlier restore does not count for a later one', () async {
      final phone = await RestorePhone.create();
      await phone.bringSongsBack(records: [backupPop, movedOutside]);
      final end = await phone.restores.finish() as RestoreMissesSongs;
      await phone.bringSongsBack(records: []);
      expect(await phone.restores.finish(without: end), isA<RestoreMissesSongs>());
      await phone.expectNothingReplaced();
    });

    test('songs in Podcasts are not waited for, and the result names them', () async {
      final phone = await RestorePhone.create();
      final podcast = songRecord(9, folder: 'Podcasts/');
      await phone.bringSongsBack(songs: [...allBack, placed(podcast, podcast)]);
      final result = await _done(phone.restores.finish());
      expect(phone.scanCount, 1);
      expect([for (final song in result.notShownAsMusic) song.title], ['Song 9.mp3']);
      await phone.expectAllRestored();
    });
  });

  group('folders', () {
    const pop = '$root/Music/Pop';
    const rock = '$root/Music/Rock';

    test('off by the user: on for a new song and marked, off for one that was here', () async {
      final phone = await RestorePhone.create(unticked: [pop, rock]);
      await phone.bringSongsBack(
        songs: [
          placed(backupPop, backupPop, isNew: false),
          placed(backupRock, backupRock),
          placed(backupOutside, movedOutside),
        ],
      );
      final result = await _done(phone.restores.finish());
      expect(result.switchedOnFolders, [(path: rock, wasOffByUser: true)]);
      expect([for (final song in result.inFoldersOff) song.title], [backupPop.title]);
      expect(phone.settings.saved[UntickedFoldersStore.untickedKey], [pop]);
      expect(phone.setting, 'old phone');
    });

    test('outside the places, for songs that a cut-off restore brought back', () async {
      final phone = await RestorePhone.create();
      await phone.bringSongsBack(
        songs: [
          placed(backupPop, backupPop, isNew: false),
          placed(backupRock, backupRock, isNew: false),
          placed(backupOutside, backupOutside, isNew: false),
        ],
        records: [
          backupPop,
          backupRock,
          backupOutside,
          songRecord(60, folder: 'Songs/Other/'),
        ],
      );
      final result = await _done(phone.restores.finish());
      expect(result.switchedOnFolders, [(path: '$root/Songs', wasOffByUser: false)]);
      expect((result.added, result.hereAlready), (0, 3));
      await phone.expectAllRestored();
      final songs = await phone.db.select(phone.db.songs).get();
      expect(songs.any((song) => song.relativePath == 'Songs/Other/'), isFalse);
    });
  });

  test('music access is taken away: nothing is replaced', () async {
    final phone = await RestorePhone.create();
    await phone.bringSongsBack();
    phone.library.isPermissionGranted = false;
    expect(await phone.restores.finish(), _notFinished(RestoreNotFinishedReason.noMusicAccess));
    await phone.expectNothingReplaced();
  });

  test('a file named "x (2).mp3" and a twin: each playlist entry gets its own song', () async {
    final phone = await RestorePhone.create();
    final second = songRecord(
      101,
      folder: 'Music/Pop/',
      fileName: 'Song 1 (2).mp3',
      title: backupPop.title,
    );
    // The same title, artist and length as the restored song.
    final twin = songRecord(102, folder: 'Music/Pop/', fileName: 'Song 1.mp3');
    await phone.bringSongsBack(
      songs: [
        placed(backupPop, second),
        placed(backupRock, backupRock),
        placed(backupOutside, movedOutside),
      ],
      records: [twin, second, backupRock, movedOutside],
    );
    await _done(phone.restores.finish());
    expect(
      (await phone.userData())['playlists'].toString(),
      contains('Song 1 (2).mp3 | Song 2.mp3'),
    );
  });

  test('two calls of finish are one; meanwhile nothing starts and nothing is dismissed', () async {
    final phone = await RestorePhone.create();
    await phone.bringSongsBack();
    final picked = await phone.restores.open(pickedAddress, copy: () async => null);
    final id = (await phone.restores.unfinished())!.id;
    final first = phone.restores.finish();
    expect(identical(phone.restores.finish(), first), isTrue);
    expect(await phone.restores.start(picked as PickedRestoreWithSongs), isFalse);
    expect(await phone.restores.dismissUnfinished(id), isFalse);
    await _done(first);
    await phone.expectAllRestored();
  });

  test('while songs come back, an earlier restore is not offered and not finished', () async {
    final phone = await RestorePhone.create();
    await phone.bringSongsBack();
    final picked = await phone.restores.open(pickedAddress, copy: () async => null);
    expect(await phone.restores.start(picked as PickedRestoreWithSongs), isTrue);
    expect(await phone.restores.unfinished(), isNull);
    expect(await phone.restores.finish(), _notFinished(RestoreNotFinishedReason.songsStillComing));
    expect(await phone.userData(), phone.before);
  });

  test('"Not now" forgets the restore and leaves songs and playlists', () async {
    final phone = await RestorePhone.create();
    await phone.bringSongsBack();
    await phone.restores.forgetEnd();
    await phone.expectNothingReplaced();
    final id = (await phone.restores.unfinished())!.id;
    expect(await phone.restores.dismissUnfinished(id), isTrue);
    expect(await phone.restores.unfinished(), isNull);
    expect(await phone.userData(), phone.before);
    expect(phone.library.songs, hasLength(4));
  });

  group('opening', () {
    late RestorePhone phone;
    setUp(() async => phone = await RestorePhone.create());

    Future<PickedRestore> open(PickedWithoutSongsKind? kind, {String? copyPath}) {
      phone.restore.files[pickedAddress] = (
        kind: kind,
        smallZip: encodeBackupZip(phone.backup),
        counts: const SongRestoreCounts(toAdd: 3),
      );
      return phone.restores.open(pickedAddress, copy: () async => copyPath);
    }

    String zipWith(String entry) =>
        fileInTestFolder(ZipEncoder().encodeBytes(Archive()..add(ArchiveFile.bytes(entry, [1]))));

    test('a small backup is looked into once and goes the usual way', () async {
      expect(await open(PickedWithoutSongsKind.small), isA<PickedRestoreUsualWay>());
      expect(phone.restore.opened, [pickedAddress]);
      phone.restore.isAvailable = false;
      expect(await open(null), isA<PickedRestoreUsualWay>());
      expect(phone.restore.opened, hasLength(1));
    });

    test('from a cloud app: only a copy without songs goes the usual way', () async {
      final small = zipWith('backup.json');
      final usual = await open(PickedWithoutSongsKind.notSeekable, copyPath: small);
      expect((usual as PickedRestoreUsualWay).copyPath, small);
      final full = zipWith('music.json');
      expect(
        await open(PickedWithoutSongsKind.notSeekable, copyPath: full),
        isA<PickedRestoreSaveToPhoneFirst>(),
      );
      expect(File(full).existsSync(), isFalse);
      expect(
        await open(PickedWithoutSongsKind.notSeekable),
        isA<PickedRestoreSaveToPhoneFirst>(),
        reason: 'too big for a copy',
      );
    });

    test('without music access it asks first, and leaves no file behind', () async {
      phone.library.isPermissionGranted = false;
      expect(await open(null), isA<PickedRestoreNeedsMusicAccess>());
      expect(phone.restore.cache.listSync(), isEmpty);
    });

    test('only the data, as before Android 10: closing deletes the copy', () async {
      phone.restore.canRestore = false;
      final picked = await open(null) as PickedRestoreWithSongs;
      expect(picked.canRestoreSongs, isFalse);
      expect(picked.document.playlists!.single.name, 'Evening');
      phone.restores.close(picked);
      expect(phone.restore.cache.listSync(), isEmpty);
    });

    test('a refused start keeps the file for a later one', () async {
      final picked = await open(null) as PickedRestoreWithSongs;
      phone.restore.nextFailures['start'] = const SongRestoreException('no');
      await expectLater(phone.restores.start(picked), throwsA(isA<SongRestoreException>()));
      expect(await phone.restores.start(picked), isTrue);
      expect(await phone.restores.start(picked), isFalse, reason: 'one runs');
    });
  });

  test('ten scans, three seconds apart', () {
    const tuning = BackupTuning();
    expect(tuning.restoredSongsScans, 10);
    expect(tuning.restoredSongsScanGap, const Duration(seconds: 3));
    final odd = Tuning.parse('{"version": 1, "backup": {"restoredSongsScans": 0}}');
    expect(odd.tuning.backup.restoredSongsScans, 10);
  });

  test('the result names a song that was never in the backup, without a file in its way', () async {
    final phone = await RestorePhone.create();
    const path = '$root/Music/Unread/one.mp3';
    await phone.bringSongsBack(
      songs: [
        for (final song in onePieceLeftOut.skip(1)) song,
        const LeftOutSong(path: path, reason: SongLeftOutReason.neverInBackup, fileInTheWay: path),
      ],
      records: const [],
    );
    final result = await _done(phone.restores.finish());
    expect(result.leftOut.last.name.path, path);
    expect(result.leftOut.last.reason, LeftOutReason.neverInBackup);
    expect(result.leftOut.last.fileInTheWay, isNull);
  });
}
