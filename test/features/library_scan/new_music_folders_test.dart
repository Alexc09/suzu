import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/unticked_folders_store.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_folder_choices.dart';
import 'package:music_player/features/library_scan/music_folder_picker_state.dart';
import 'package:music_player/features/library_scan/music_folder_picker_view_model.dart';
import 'package:music_player/features/settings/backup/per_phone_settings.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

/// A phone whose files can change between scans (a folder copied into Music).
class _ChangingLibrary extends FakeLibraryService {
  _ChangingLibrary(this.songsNow) : super(isPermissionGranted: true);

  List<SongRecord> songsNow;

  FakeLibraryService get _now => FakeLibraryService(songs: songsNow, isPermissionGranted: true);

  @override
  Future<List<MusicFolder>> listMusicFolders() => _now.listMusicFolders();

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async {
    scannedFolderPaths.add(folderPaths);
    return _now.scanSongs(folderPaths);
  }
}

// Made-up folders: Music/Pop (ticked), Music/Podcasts (unticked), later Music/New Band.
final _pop = songRecord(1, folder: 'Music/Pop/');
final _podcast = songRecord(2, folder: 'Music/Podcasts/');
final _newBand = songRecord(3, folder: 'Music/New Band/');
const _popPath = '$musicRoot/Pop';
const _podcastsPath = '$musicRoot/Podcasts';
const _newBandPath = '$musicRoot/New Band';

void main() {
  late AppDatabase db;
  late _ChangingLibrary library;
  late InMemorySettingsStore settings;
  late ProviderContainer container;

  setUp(() {
    db = inMemoryDatabase();
    library = _ChangingLibrary([_pop, _podcast]);
    settings = InMemorySettingsStore();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(library),
        sharedSettingsStoreProvider.overrideWithValue(settings),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<Set<String>> scannedTitles() async => {
    for (final song in await db.select(db.songs).get())
      if (!song.isMissing) song.title,
  };

  Future<MusicFolderPickerLoaded> picker() async {
    container.listen(musicFolderPickerProvider, (_, _) {});
    await container.read(musicFolderPickerProvider.notifier).load();
    return container.read(musicFolderPickerProvider) as MusicFolderPickerLoaded;
  }

  /// The choice as an older version saved it: only the ticked folders, in the database.
  Future<void> savedByOlderVersion(List<String> tickedRelativeFolders) =>
      container.read(libraryRepositoryProvider).setPickedFolders([
        for (final folder in tickedRelativeFolders)
          PickedFolder(
            path: '/storage/emulated/0/${folder.substring(0, folder.length - 1)}',
            relativePath: folder,
          ),
      ]);

  test('a new folder in Music is ticked and scanned; an unticked one stays unticked', () async {
    final first = await picker();
    container.read(musicFolderPickerProvider.notifier).toggle(_podcastsPath);
    expect((container.read(musicFolderPickerProvider) as MusicFolderPickerLoaded).tickedPaths, {
      _popPath,
    });
    await container.read(musicFolderPickerProvider.notifier).saveAndScan();
    await container.read(libraryScanProvider.notifier).scan();
    expect(first.folders, hasLength(2));

    library.songsNow = [_pop, _podcast, _newBand];
    await container.read(libraryScanServiceProvider).scanPickedFolders();

    expect(await scannedTitles(), {_pop.title, _newBand.title});
    final again = await picker();
    expect(again.tickedPaths, {_popPath, _newBandPath});
    expect(again.hasUnsavedChanges, isFalse, reason: 'the new folder is already in the library');
  });

  test('a choice saved by an older version keeps every tick and untick', () async {
    await savedByOlderVersion(['Music/Pop/']);

    // The first read after the update saves Podcasts (present, not ticked) as unticked.
    final choices = container.read(musicFolderChoicesProvider);
    expect(await choices.tickedPaths(await library.listMusicFolders()), {_popPath});
    expect(await container.read(untickedFoldersStoreProvider).read(), {_podcastsPath});

    library.songsNow = [_pop, _podcast, _newBand];
    final outcome = await container.read(libraryScanServiceProvider).scanPickedFolders();
    expect(outcome.report.addedCount, 2);
    expect(await scannedTitles(), {_pop.title, _newBand.title});
  });

  test('the older choice is not turned into unticks from an empty folder list', () async {
    await savedByOlderVersion(['Music/Pop/']);
    final choices = container.read(musicFolderChoicesProvider);
    expect(await choices.tickedPaths(const []), isEmpty);
    expect(await container.read(untickedFoldersStoreProvider).read(), isNull);
  });

  test('first start: nothing chosen yet, so nothing is scanned', () async {
    final choices = container.read(musicFolderChoicesProvider);
    expect(await choices.tickedPaths(await library.listMusicFolders()), isNull);
    await container.read(libraryScanServiceProvider).scanPickedFolders();
    expect(await scannedTitles(), isEmpty);
    expect((await picker()).savedPaths, isEmpty);
  });

  test('unticking every folder still counts as a choice; a later new folder is ticked', () async {
    await picker();
    container.read(musicFolderPickerProvider.notifier)
      ..toggle(_popPath)
      ..toggle(_podcastsPath);
    await container.read(musicFolderPickerProvider.notifier).saveAndScan();
    await container.read(libraryScanProvider.notifier).scan();
    expect(await scannedTitles(), isEmpty);

    library.songsNow = [_pop, _podcast, _newBand];
    expect((await picker()).tickedPaths, {_newBandPath});
  });

  test('a folder gone from the phone stays unticked when the checklist is saved again', () async {
    await savedByOlderVersion(['Music/Pop/']);
    final choices = container.read(musicFolderChoicesProvider);
    await choices.tickedPaths(await library.listMusicFolders());

    library.songsNow = [_pop];
    await choices.save(await library.listMusicFolders(), {_popPath});
    expect(await container.read(untickedFoldersStoreProvider).read(), {_podcastsPath});

    library.songsNow = [_pop, _podcast];
    expect(await choices.tickedPaths(await library.listMusicFolders()), {_popPath});
  });

  test('the unticked folders stay on this phone (not in a backup)', () {
    expect(isPerPhoneSetting(UntickedFoldersStore.untickedKey), isTrue);
  });
}
