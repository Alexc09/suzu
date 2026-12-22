import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart' hide MusicFolder;
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/library_scan/library_scan_state.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

/// A cover is kept by its song's MediaStore id, which says nothing about the picture in the file.
void main() {
  final blue = Uint8List.fromList([1]);
  final green = Uint8List.fromList([2]);
  final red = Uint8List.fromList([3]);

  late AppDatabase db;
  late ChangingLibraryService library;
  late FakeSongRescueService rescue;
  late ProviderContainer container;

  setUp(() async {
    db = inMemoryDatabase();
    library = ChangingLibraryService(
      songs: [songRecord(1), songRecord(2), songRecord(3, albumId: 8)],
      covers: {1: blue, 3: red},
    );
    rescue = FakeSongRescueService();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        libraryServiceProvider.overrideWithValue(library),
        songRescueServiceProvider.overrideWithValue(rescue),
      ],
    );
    await container.read(libraryRepositoryProvider).setPickedFolders([
      const PickedFolder(path: musicRoot, relativePath: 'Music/'),
    ]);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> scan() async {
    await container.read(libraryScanProvider.notifier).scan();
    expect(container.read(libraryScanProvider), isA<LibraryScanFinished>());
    await pumpEventQueue();
  }

  /// Every cover a screen shows of song [id], from now on.
  List<Uint8List?> shownCoversOf(int id) {
    final shown = <Uint8List?>[];
    container.listen(artworkProvider((mediaStoreId: id, sizePx: 96)), (_, cover) {
      if (!cover.isLoading) shown.add(cover.value);
    }, fireImmediately: true);
    return shown;
  }

  /// The first scan, and the covers of songs 1, 2 and 3 on screen.
  Future<List<List<Uint8List?>>> open() async {
    await scan();
    final shown = [
      for (final id in [1, 2, 3]) shownCoversOf(id),
    ];
    await pumpEventQueue();
    expect([for (final covers in shown) covers.last], [blue, null, red]);
    library.loadedCovers.clear();
    return shown;
  }

  for (final (name, file) in [
    ('another size', songRecord(1, sizeBytes: 3000001)),
    ('another change date', songRecord(1, dateModifiedSec: 1700000009)),
  ]) {
    test('a file with $name: an open screen shows its new cover', () async {
      final shown = await open();
      library
        ..songs = [file, ...library.songs.skip(1)]
        ..covers[1] = green;
      await scan();
      expect(shown.first.last, green);
    });
  }

  test('a cover that is on no screen is loaded again the next time', () async {
    await scan();
    final cache = container.read(artworkCacheProvider);
    expect(await cache.load(1, 300), blue);
    library
      ..songs = [songRecord(1, sizeBytes: 9), ...library.songs.skip(1)]
      ..covers.remove(1);
    await scan();
    expect(await cache.load(1, 300), isNull);
  });

  test('songs of its album can show its picture and load again; others keep theirs', () async {
    final shown = await open();
    library
      ..songs = [songRecord(1, sizeBytes: 9), ...library.songs.skip(1)]
      ..covers[1] = green
      ..covers[2] = green;
    await scan();
    expect([for (final covers in shown) covers.last], [green, green, red]);
    expect(library.loadedCovers, unorderedEquals([1, 2]));
  });

  group('the notification, the widgets and the car hear in one call of', () {
    for (final (name, file) in [
      ('a file of the same date and another size', songRecord(1, sizeBytes: 9)),
      ('a file of another date', songRecord(1, dateModifiedSec: 1700000009)),
    ]) {
      test('$name, with the songs of its album', () async {
        await open();
        library.changedCovers.clear();
        library.songs = [file, ...library.songs.skip(1)];
        await scan();
        expect(library.changedCovers, [
          unorderedEquals([1, 2]),
        ]);
      });
    }

    test('a song that was put back: the same size as before, another date', () async {
      await open();
      library.changedCovers.clear();
      rescue.broken.add((mediaStoreId: 1, fileName: 'Song 1.mp3', path: songRecord(1).path));
      library.songs = [
        songRecord(1, sizeBytes: 9, dateModifiedSec: 1700000005),
        ...library.songs.skip(1),
      ];
      await scan();
      rescue.broken.clear();
      library
        ..changedCovers.clear()
        ..songs = [songRecord(1, dateModifiedSec: 1700000009), ...library.songs.skip(1)];
      await scan();
      expect(library.changedCovers, [
        unorderedEquals([1, 2]),
      ]);
    });

    test('no song when no file changed', () async {
      await open();
      library.changedCovers.clear();
      await scan();
      expect(library.changedCovers, isEmpty);
    });
  });

  test('a scan with no changed file loads no cover and changes nothing on screen', () async {
    final shown = await open();
    final before = [for (final covers in shown) covers.length];
    await scan();
    expect(library.loadedCovers, isEmpty);
    expect([for (final covers in shown) covers.length], before);
  });

  test('nor does an empty file, or a cut-off one that waits to be put back', () async {
    final emptyFile = songRecord(1, sizeBytes: 0);
    library.songs = [emptyFile, ...library.songs.skip(1)];
    await open();
    rescue.broken.add((mediaStoreId: 2, fileName: 'Song 2.mp3', path: songRecord(2).path));
    library.songs = [emptyFile, songRecord(2, sizeBytes: 9), library.songs.last];
    await scan();
    await scan();
    expect(library.loadedCovers, isEmpty);
  });

  test('a new song under the id of another file does not get the old cover', () async {
    final shown = await open();
    library
      ..songs = [songRecord(1, fileName: 'New.mp3', sizeBytes: 9), ...library.songs.skip(1)]
      ..covers[1] = green;
    await scan();
    expect(shown.first.last, green);
  });

  test('Android numbered the songs again: open screens load the covers again', () async {
    final shown = await open();
    library
      ..songs = [
        songRecord(3, fileName: 'Song 1.mp3'),
        songRecord(2),
        songRecord(1, fileName: 'Song 3.mp3', albumId: 8),
      ]
      ..covers[1] = red
      ..covers[3] = blue;
    await scan();
    expect([for (final covers in shown) covers.last], [red, null, blue]);
  });
}
