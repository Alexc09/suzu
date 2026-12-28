import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/backup/restore_library.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/music_places_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/unticked_folders_store.dart';
import 'package:music_player/features/library_scan/music_places.dart';
import 'package:music_player/features/library_scan/restore_library.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

const _root = '/storage/emulated/0';

final _libraryProvider = Provider<RestoreLibrary>(ScanningRestoreLibrary.new);

/// Can end the app at the write of one settings key.
class _Settings extends InMemorySettingsStore {
  _Settings(super.initial);

  String? failsAtKey;

  @override
  Future<void> write(Map<String, Object?> settings) {
    if (failsAtKey case final key? when '${settings[key]}' != '${saved[key]}') {
      throw StateError('The app ended before $key was saved');
    }
    return super.write(settings);
  }
}

void main() {
  late AppDatabase db;
  late ChangingLibraryService library;
  late _Settings settings;
  late ProviderContainer app;

  /// Songs in [folders], with these places and unticked folders of the user.
  void phone(
    List<String> folders, {
    List<String>? unticked = const [],
    List<String> added = const [],
    List<String> removed = const [],
  }) {
    db = inMemoryDatabase();
    library = ChangingLibraryService(
      songs: [for (final (i, folder) in folders.indexed) songRecord(i + 1, folder: folder)],
      covers: {},
    );
    settings = _Settings({
      UntickedFoldersStore.untickedKey: ?unticked,
      MusicPlacesStore.addedKey: added,
      MusicPlacesStore.removedKey: removed,
    });
    app = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(library),
        sharedSettingsStoreProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(() async {
      app.dispose();
      await db.close();
    });
  }

  Future<RestoredFolders> switchOn({List<String> added = const [], List<String> here = const []}) =>
      app
          .read(_libraryProvider)
          .switchOn(
            ofNewSongs: {for (final folder in added) '$_root/$folder'},
            ofSongsHere: {for (final folder in here) '$_root/$folder'},
          );

  /// The folders whose songs the library has after a scan.
  Future<Set<String>> foldersInLibrary() async {
    expect(await app.read(_libraryProvider).scan(), RestoreScan.done);
    return {
      for (final song in await db.select(db.songs).get())
        if (!song.isMissing) song.relativePath,
    };
  }

  test('a folder outside the places comes in alone: its neighbours and parent stay off', () async {
    phone(['Music/', 'Songs/', 'Songs/Pop/', 'Songs/Pop/Live/', 'Songs/Rock/']);
    final done = await switchOn(added: ['Songs/Pop']);
    expect(done.switchedOn, {'$_root/Songs/Pop': false});
    expect(await app.read(musicPlacesProvider).added(), ['Songs/Pop/']);
    expect(await foldersInLibrary(), {'Music/', 'Songs/Pop/'});
  });

  test('many folders give one place, and only they are on', () async {
    phone(['Songs/', 'Songs/A/', 'Songs/B/', 'Songs/C/', 'Other/']);
    await switchOn(added: ['Songs/A'], here: ['Songs/B']);
    expect(await app.read(musicPlacesProvider).added(), ['Songs/']);
    expect(await foldersInLibrary(), {'Songs/A/', 'Songs/B/'});
  });

  test('an unticked folder comes on for new songs only, and is marked', () async {
    phone(
      ['Music/New/', 'Music/Here/', 'Music/Off/'],
      unticked: ['$_root/Music/New', '$_root/Music/Here', '$_root/Music/Off'],
    );
    final done = await switchOn(added: ['Music/New'], here: ['Music/New', 'Music/Here']);
    expect(done.switchedOn, {'$_root/Music/New': true});
    expect(done.keptOff, {'$_root/Music/Here'});
    expect(await foldersInLibrary(), {'Music/New/'});
  });

  test('with Music removed, only the folder of the new songs comes back', () async {
    phone(['Music/', 'Music/New/', 'Music/Here/', 'Download/'], removed: ['Music/']);
    final done = await switchOn(added: ['Music/New'], here: ['Music/Here']);
    expect(done.switchedOn, {'$_root/Music/New': true});
    expect(done.keptOff, {'$_root/Music/Here'});
    expect(await foldersInLibrary(), {'Music/New/', 'Download/'});
  });

  test('new songs directly in a removed Music bring back Music, not its subfolders', () async {
    phone(['Music/', 'Music/Here/'], removed: ['Music/']);
    await switchOn(added: ['Music']);
    expect(await app.read(musicPlacesProvider).removedDefaults(), isEmpty);
    expect(await foldersInLibrary(), {'Music/'});
  });

  test('a folder that Android does not list yet comes on at a later call', () async {
    phone(['Music/'], unticked: ['$_root/Music/Late']);
    expect((await switchOn(added: ['Songs/Late', 'Music/Late'])).switchedOn, isEmpty);
    expect(await app.read(musicPlacesProvider).added(), isEmpty);
    library.songs = [
      ...library.songs,
      songRecord(8, folder: 'Songs/Late/'),
      songRecord(9, folder: 'Music/Late/'),
    ];
    expect((await switchOn(added: ['Songs/Late', 'Music/Late'])).switchedOn, {
      '$_root/Songs/Late': false,
      '$_root/Music/Late': true,
    });
    expect(await foldersInLibrary(), {'Music/', 'Songs/Late/', 'Music/Late/'});
  });

  test('nothing is written when all folders are on already', () async {
    phone(['Music/Pop/', 'Songs/'], added: ['Songs/']);
    final done = await switchOn(added: ['Music/Pop'], here: ['Songs']);
    expect(done.switchedOn, isEmpty);
    expect(done.keptOff, isEmpty);
    expect(settings.writeCount, 0);
  });

  test('before the user ever chose, the folders of the places stay on', () async {
    phone(['Music/Pop/', 'Songs/', 'Other/'], unticked: null);
    await switchOn(added: ['Songs']);
    expect(await foldersInLibrary(), {'Music/Pop/', 'Songs/'});
  });

  group('a choice of an older version, saved as the ticked folders only', () {
    setUp(() async {
      phone(['Music/On/', 'Music/Off/', 'Songs/'], unticked: null);
      await app.read(libraryRepositoryProvider).setPickedFolders([
        const PickedFolder(path: '$_root/Music/On', relativePath: 'Music/On/'),
      ]);
    });

    test('is taken over, so what was off stays off', () async {
      await switchOn(added: ['Songs']);
      expect(await foldersInLibrary(), {'Music/On/', 'Songs/'});
    });

    test('is not forgotten while Android lists none of its folders', () async {
      final songs = library.songs;
      library.songs = songs.where((song) => song.relativePath == 'Songs/').toList();
      await switchOn(added: ['Songs']);
      library.songs = songs;
      expect(await foldersInLibrary(), {'Music/On/'});
    });
  });

  for (final key in [UntickedFoldersStore.untickedKey, MusicPlacesStore.addedKey]) {
    test('the app ends before $key is saved: neighbours stay off afterwards', () async {
      phone(['Songs/A/', 'Songs/B/', 'Songs/C/']);
      settings.failsAtKey = key;
      await expectLater(switchOn(added: ['Songs/A', 'Songs/C']), throwsStateError);
      settings.failsAtKey = null;
      app.invalidate(keyValueSettingsProvider);
      await switchOn(added: ['Songs/A', 'Songs/C']);
      expect(await foldersInLibrary(), {'Songs/A/', 'Songs/C/'});
    });
  }

  test('a scan without music access, or one that fails, says so', () async {
    phone(['Music/']);
    final blocked = _Blocked();
    final other = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(blocked),
        sharedSettingsStoreProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(other.dispose);
    blocked.error = const AudioPermissionDeniedException();
    expect(await other.read(_libraryProvider).scan(), RestoreScan.noMusicAccess);
    blocked.error = StateError('no media store');
    expect(await other.read(_libraryProvider).scan(), RestoreScan.failed);
  });
}

class _Blocked extends ChangingLibraryService {
  _Blocked() : super(songs: [], covers: {});

  late Object error;

  @override
  Future<List<MusicFolder>> listMusicFolders() async => throw error;
}
