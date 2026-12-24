import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/unticked_folders_store.dart';
import 'package:music_player/features/library_scan/library_folder_check.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/library_scan/music_places.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

const String _card = '1A2B-3C4D';

ExportFolder _picked(String relativePath, {String storageRoot = phoneStorageRoot}) => ExportFolder(
  treeUri: 'tree:$storageRoot:$relativePath',
  storageRoot: storageRoot,
  relativePath: relativePath,
  label: relativePath,
);

SongRecord _onCard(int id, String folder) {
  final song = songRecord(id, folder: folder);
  return SongRecord(
    mediaStoreId: id,
    path: '/storage/$_card/$folder${song.fileName}',
    relativePath: folder,
    fileName: song.fileName,
    title: song.title,
    artist: song.artist,
    album: song.album,
    albumArtist: song.albumArtist,
    albumId: song.albumId,
    durationMs: song.durationMs,
    sizeBytes: song.sizeBytes,
    mimeType: song.mimeType,
    dateAddedSec: song.dateAddedSec,
    dateModifiedSec: song.dateModifiedSec,
  );
}

void main() {
  late AppDatabase db;
  late InMemorySettingsStore settings;

  setUp(() {
    db = inMemoryDatabase();
    settings = InMemorySettingsStore();
  });
  tearDown(() => db.close());

  ProviderContainer app({List<SongRecord> songs = const []}) {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedSettingsStoreProvider.overrideWithValue(settings),
        libraryServiceProvider.overrideWithValue(
          FakeLibraryService(songs: songs, isPermissionGranted: true),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  void untick(List<String> paths) => settings.saved = {UntickedFoldersStore.untickedKey: paths};

  test('says for each folder what the scan does', () async {
    untick(['$musicRoot/Podcasts', '/storage/$_card/Music/Old']);
    final folders = [
      (picked: _picked('Music/New'), song: songRecord(1, folder: 'Music/New/'), isShown: true),
      (
        picked: _picked('Music/Podcasts'),
        song: songRecord(2, folder: 'Music/Podcasts/'),
        isShown: false,
      ),
      (
        picked: _picked('Music/Podcasts/Live'),
        song: songRecord(3, folder: 'Music/Podcasts/Live/'),
        isShown: true,
      ),
      (picked: _picked('Documents'), song: songRecord(4, folder: 'Documents/'), isShown: false),
      (picked: _picked('Music', storageRoot: _card), song: _onCard(5, 'Music/'), isShown: true),
      (
        picked: _picked('Music/Old', storageRoot: _card),
        song: _onCard(6, 'Music/Old/'),
        isShown: false,
      ),
      // Unticked on the phone, not on the card.
      (
        picked: _picked('Music/Podcasts', storageRoot: _card),
        song: _onCard(7, 'Music/Podcasts/'),
        isShown: true,
      ),
    ];
    final container = app(songs: [for (final folder in folders) folder.song]);
    await container.read(libraryScanServiceProvider).scanPickedFolders();
    final scanned = {for (final song in await db.select(db.songs).get()) song.title};
    final isShown = await container.read(libraryFolderCheckProvider).read();
    for (final (:picked, :song, isShown: expected) in folders) {
      expect(scanned.contains(song.title), expected, reason: 'the scan, ${picked.treeUri}');
      expect(isShown(picked), expected, reason: 'the answer, ${picked.treeUri}');
    }
  });

  test('capitals make no difference', () async {
    untick(['/storage/$_card/Music/Old']);
    final isShown = await app().read(libraryFolderCheckProvider).read();
    expect(isShown(_picked('music/old', storageRoot: _card.toLowerCase())), isFalse);
    expect(isShown(_picked('music/new')), isTrue);
  });

  test('the picker’s own name for Documents', () async {
    untick([]);
    final container = app();
    var isShown = await container.read(libraryFolderCheckProvider).read();
    expect(isShown(_picked('Music', storageRoot: 'home')), isFalse);
    await container.read(musicPlacesProvider).add('Documents/');
    isShown = await container.read(libraryFolderCheckProvider).read();
    expect(isShown(_picked('', storageRoot: 'home')), isTrue);
  });

  test('never for a cloud drive or a whole storage', () async {
    untick([]);
    final isShown = await app().read(libraryFolderCheckProvider).read();
    expect(isShown(const ExportFolder(treeUri: 'tree:cloud', label: 'My drive')), isFalse);
    expect(isShown(_picked('')), isFalse);
  });

  test('nothing before the first choice; a choice of an older version counts', () async {
    final container = app();
    var isShown = await container.read(libraryFolderCheckProvider).read();
    expect(isShown(_picked('Music')), isFalse);
    await container.read(libraryRepositoryProvider).setPickedFolders([
      const PickedFolder(path: musicRoot, relativePath: 'Music/'),
    ]);
    isShown = await container.read(libraryFolderCheckProvider).read();
    expect(isShown(_picked('Music')), isTrue);
  });
}
