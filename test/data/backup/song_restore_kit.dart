import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/backup/song_restore_result.dart';
import 'package:music_player/data/backup/song_restores.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/unticked_folders_store.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/restore_library.dart';
import 'package:music_player/features/library_scan/song_record_mapping.dart';
import 'package:music_player/features/settings/backup/song_restore_wiring.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_full_backup_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/fake_song_restore_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../features/library_scan/scan_test_kit.dart';
import '../test_kit.dart';
import 'backup_test_kit.dart';

const root = '/storage/emulated/0';
const pickedAddress = 'content://picked/full.zip';

/// A setting that is in the backup, with another value on the new phone.
const settingKey = 'madeUpSetting';

final SongRecord backupPop = songRecord(1, folder: 'Music/Pop/');
final SongRecord backupRock = songRecord(2, folder: 'Music/Rock/');
final SongRecord backupOutside = songRecord(3, folder: 'Songs/');
final SongRecord ownSong = songRecord(50, folder: 'Music/Mine/');

/// Where [backupOutside] is on the new phone: Android lets no app write to `Songs/`.
final SongRecord movedOutside = songRecord(103, folder: 'Music/Songs/', fileName: 'Song 3.mp3');

/// More songs than one piece holds, so that those that are here come in the second.
final List<RestoredSong> onePieceLeftOut = [
  for (var i = 0; i < FakeSongRestoreService.songsPerPiece; i++)
    LeftOutSong(path: '$root/Music/Bad/$i.mp3', reason: SongLeftOutReason.damaged),
];

PlacedSong placed(SongRecord before, SongRecord here, {bool isNew = true}) =>
    PlacedSong(path: before.path, pathHere: here.path, isNew: isNew);

final List<RestoredSong> allBack = [
  ...onePieceLeftOut,
  placed(backupPop, backupPop),
  placed(backupRock, backupRock),
  placed(backupOutside, movedOutside),
];

/// Where a restore can be made to fail, or the app to end.
enum Step {
  /// Kotlin's note of the restore.
  unfinished,
  secondPiece,
  readFile,
  switchOn,
  scan,

  /// Everything is ready, the tables come next.
  sound,
  forgetUnfinished,
}

class _Library extends ChangingLibraryService {
  _Library(this._phone) : super(songs: [], covers: {});
  final RestorePhone _phone;

  @override
  Future<List<MusicFolder>> listMusicFolders() async {
    await _phone.reach(Step.switchOn);
    if (!isPermissionGranted) throw const AudioPermissionDeniedException();
    return super.listMusicFolders();
  }

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async {
    await _phone.reach(Step.scan);
    _phone.scanCount++;
    _phone.beforeScan?.call(_phone.scanCount);
    return super.scanSongs(folderPaths);
  }
}

class _Sound extends FakeSoundService {
  _Sound(this._phone);
  final RestorePhone _phone;

  @override
  Future<void> importSettings(Map<String, Object?> settings) async {
    await _phone.reach(Step.sound);
    return super.importSettings(settings);
  }
}

class RestorePhoneSettings extends InMemorySettingsStore {
  RestorePhoneSettings(super.initial);

  /// The next write of another [settingKey] fails, as on a full phone.
  bool isFullAtRestore = false;

  @override
  Future<void> write(Map<String, Object?> settings) async {
    if (isFullAtRestore && settings[settingKey] != saved[settingKey]) {
      isFullAtRestore = false;
      throw const FileSystemException('No space left on device');
    }
    await super.write(settings);
  }
}

/// A phone with songs and playlists of its own, on which a backup with songs of another phone is
/// restored with the app's real parts; only Android's side is made up. [startApp] is a new run of the
/// app on the same phone.
class RestorePhone {
  RestorePhone._(this.backup, this.expected, {List<String> unticked = const []})
    : settings = RestorePhoneSettings({
        settingKey: 'new phone',
        UntickedFoldersStore.untickedKey: unticked,
      });

  static Future<RestorePhone> create({List<String> unticked = const []}) async {
    final old = BackupPhone(settings: {settingKey: 'old phone'});
    final ids = await seedSongs(old.db, [
      for (final record in [backupPop, backupRock, backupOutside]) scannedSongFromRecord(record),
    ]);
    await _addUserData(old.db, 'Evening', ids);
    await old.db
        .into(old.db.smartPlaylists)
        .insert(
          SmartPlaylistsCompanion.insert(
            name: 'In Songs',
            rulesJson: smartRulesToJsonText(const [
              SmartRule(field: SmartField.folder, op: SmartOp.isIn, values: ['Songs/']),
            ]),
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
          ),
        );
    final phone = RestorePhone._(
      await old.service.snapshot(),
      await userDataOf(old.db),
      unticked: unticked,
    );
    await old.close();
    phone.library.songs = [ownSong];
    phone.startApp();
    await phone.app.read(libraryScanProvider.notifier).scan();
    final own = (await phone.db.select(phone.db.songs).get()).single;
    await _addUserData(phone.db, 'Own', [own.id]);
    phone.before = await userDataOf(phone.db);
    phone.scanCount = 0;
    addTearDown(phone._close);
    return phone;
  }

  static Future<void> _addUserData(AppDatabase db, String playlist, List<int> ids) async {
    await seedPlaylist(db, playlist, ids);
    await db
        .into(db.favourites)
        .insert(FavouritesCompanion(songId: Value(ids.last), addedAt: Value(DateTime.utc(2026))));
    await db
        .into(db.songNotes)
        .insert(
          SongNotesCompanion.insert(
            songId: Value(ids.first),
            words: 'Note of $playlist',
            writtenAt: DateTime.utc(2026),
          ),
        );
  }

  final BackupDocument backup;

  /// [userDataOf] the phone that made the backup, and of this one before the restore.
  final Map<String, Object?> expected;
  late final Map<String, Object?> before;

  final AppDatabase db = inMemoryDatabase();
  final RestorePhoneSettings settings;
  final Directory _disk = Directory.systemTemp.createTempSync('song-restore-test-');
  late final ChangingLibraryService library = _Library(this);
  final FakeFullBackupService fullBackups = FakeFullBackupService();
  late final FakeSongRestoreService restore = FakeSongRestoreService(
    cache: Directory('${_disk.path}/cache')..createSync(),
    kept: Directory('${_disk.path}/kept')..createSync(),
    backups: fullBackups,
  )..onCall = _onRestoreCall;
  late final FakeSoundService sound = _Sound(this);

  /// What the screens need besides, from the next [startApp] on.
  List<Override> screenOverrides = const [];

  late ProviderContainer app;
  SongRestores get restores => app.read(songRestoresProvider);

  int scanCount = 0;

  /// Called with the number of the scan before it reads the songs.
  void Function(int scan)? beforeScan;

  Step? _stop;
  bool _isEnd = false;
  Completer<void> _reached = Completer();

  void startApp() {
    app = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedSettingsStoreProvider.overrideWithValue(settings),
        libraryServiceProvider.overrideWithValue(library),
        songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
        songRestoreServiceProvider.overrideWithValue(restore),
        backupFolderServiceProvider.overrideWithValue(FakeBackupFolderService()),
        soundServiceProvider.overrideWithValue(sound),
        backupTemporaryFolderProvider.overrideWithValue(() async => _disk),
        backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async {
          await reach(Step.readFile);
          return await work();
        }),
        tuningProvider.overrideWithValue(
          const Tuning(backup: BackupTuning(restoredSongsScans: 4, restoredSongsScanGapSeconds: 0)),
        ),
        restoreLibraryProvider.overrideWith(ScanningRestoreLibrary.new),
        ...screenOverrides,
      ],
    );
  }

  Future<void> _onRestoreCall(String call) async {
    if (call == 'unfinished') await reach(Step.unfinished);
    if (call == 'forgetUnfinished') await reach(Step.forgetUnfinished);
    if (call == 'placedSongs' && (++_pieceCalls).isEven) await reach(Step.secondPiece);
  }

  int _pieceCalls = 0;

  /// Fails or never answers when a test stops the restore at [step].
  Future<void> reach(Step step) async {
    if (step != _stop) return;
    _stop = null;
    _reached.complete();
    if (_isEnd) await Completer<void>().future;
    if (step.index <= Step.secondPiece.index || step == Step.forgetUnfinished) {
      throw SongRestoreException('$step failed');
    }
    throw FileSystemException('$step failed');
  }

  Future<FinishedRestore> finishFailingAt(Step step) {
    _stop = step;
    _isEnd = false;
    _reached = Completer();
    return restores.finish();
  }

  /// The app ends at [step] of finishing; then it is opened again.
  Future<void> endAppAt(Step step) async {
    _stop = step;
    _isEnd = true;
    _reached = Completer();
    unawaited(restores.finish());
    await _reached.future.timeout(const Duration(seconds: 10));
    await pumpEventQueue();
    startApp();
  }

  /// Opens the backup and starts; Android then writes [records], and says [songs].
  Future<void> bringSongsBack({List<RestoredSong>? songs, List<SongRecord>? records}) async {
    restore.files[pickedAddress] = (
      kind: null,
      smallZip: encodeBackupZip(backup),
      counts: const SongRestoreCounts(toAdd: 3),
    );
    final picked = await restores.open(pickedAddress, copy: () async => fail('no copy needed'));
    expect(await restores.start(picked as PickedRestoreWithSongs), isTrue);
    library.songs = [
      ...library.songs,
      ...records ?? [backupPop, backupRock, movedOutside],
    ];
    restore.songsBack(songs ?? allBack);
  }

  Future<Map<String, Object?>> userData() => userDataOf(db);
  Object? get setting => settings.saved[settingKey];

  Future<void> expectNothingReplaced() async {
    expect(await userData(), before);
    expect(setting, 'new phone');
    expect(await restores.unfinished(), isNotNull, reason: 'the playlists still wait');
  }

  Future<void> expectAllRestored() async {
    expect(await userData(), expected);
    expect(setting, 'old phone');
  }

  Future<void> _close() async {
    app.dispose();
    await db.close();
    _disk.deleteSync(recursive: true);
  }
}
