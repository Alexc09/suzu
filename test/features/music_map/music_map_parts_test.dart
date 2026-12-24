import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/song_facts_repository.dart';
import 'package:music_player/data/settings/map_parts_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/music_map/music_map_provider.dart';
import 'package:music_player/shared/song_lists/library_songs.dart';

import '../../data/music_map/map_test_kit.dart';
import '../../data/test_kit.dart';
import '../analysis_fakes.dart';

const _jpop = 'Pop---J-pop';
const _kpop = 'Pop---K-pop';

/// The other pop styles. Two songs of one at most, too few for a place.
final _rest = [
  for (final style in allStyles)
    if (style.startsWith('Pop---') && style != _jpop && style != _kpop) style,
];

class _FullDisk extends InMemorySettingsStore {
  @override
  Future<void> write(Map<String, Object?> settings) async => throw const FormatException('full');
}

/// Reading takes time, as on a phone, so the map waits between two of its loads.
class _SlowFacts extends SongFactsRepository {
  _SlowFacts(super.db, super.labelTuning, super.tagTuning);

  @override
  Future<Set<int>> mixSongIds() async {
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return super.mixSongIds();
  }
}

/// Which parts show: chosen when the map opens, kept while it is open, saved for the next time.
/// All songs are pop: 45 J-pop, 2 K-pop, one too few for a place of their own, and 17 songs of
/// other styles, two of each at most.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late InMemorySettingsStore settings;
  late ProviderContainer container;
  late List<int> jpopIds, otherIds;
  final random = Random(1);
  var songsSeeded = 0;

  Future<List<int>> addSongs(int count, {String? style}) async {
    final ids = await seedSongs(db, [for (var i = 0; i < count; i++) scannedSong(++songsSeeded)]);
    if (style == null) return ids;
    for (final id in ids) {
      await seedAnalysis(
        db,
        id,
        embedding: axisEmbedding(0, random),
        styles: [(style, 0.6)],
        danceability: 0.9,
        moodHappy: 0.9,
        moodRelaxed: 0.1,
      );
    }
    return ids;
  }

  Future<void> fixStyle(int id, String style) async {
    for (final (action, value) in [(LabelFixAction.clear, null), (LabelFixAction.set, style)]) {
      await db
          .into(db.labelFixes)
          .insert(
            LabelFixesCompanion.insert(
              songId: Value(id),
              field: LabelField.style,
              action: action,
              value: Value(value),
              createdAt: DateTime(2026),
            ),
          );
    }
  }

  ProviderContainer containerWith(InMemorySettingsStore store, {Set<int> failed = const {}}) {
    final made = ProviderContainer(
      // A second try would hide what the first one did.
      retry: (_, _) => null,
      overrides: [
        songFactsRepositoryProvider.overrideWithValue(
          _SlowFacts(db, const LabelTuning(), const SongTagTuning()),
        ),
        databaseProvider.overrideWithValue(db),
        ...(FakeAnalysis()..failedSongs = failed).overrides,
        sharedSettingsStoreProvider.overrideWithValue(store),
        tuningProvider.overrideWithValue(Tuning(musicMap: shippedMapTuning)),
      ],
    );
    addTearDown(made.dispose);
    return made;
  }

  setUp(() async {
    songsSeeded = 0;
    db = inMemoryDatabase();
    jpopIds = await addSongs(45, style: _jpop);
    otherIds = [
      ...await addSongs(2, style: _kpop),
      for (var i = 0; i < 17; i++) ...await addSongs(1, style: _rest[i % _rest.length]),
    ];
    settings = InMemorySettingsStore();
    container = containerWith(settings);
  });

  tearDown(() => db.close());

  Future<MusicMap> settledMap([ProviderContainer? of]) async {
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final map = await (of ?? container).read(musicMapProvider.future);
    return map!;
  }

  /// Opens the map, and gives it with what closes it.
  Future<(MusicMap, Future<void> Function())> open() async {
    final page = container.listen(musicMapProvider, (_, _) {});
    return (
      await settledMap(),
      () async {
        page.close();
        await Future<void>.delayed(Duration.zero);
      },
    );
  }

  Object? savedParts() => settings.saved[MapPartsStore.partsKey];

  test('a big part has its own place at the first opening, and is saved', () async {
    final (map, _) = await open();
    expect(map.songIdsByKind.keys, [MapKind('Pop'), MapKind('Pop---J-pop')]);
    expect(map.songIdsOf(MapKind('Pop---J-pop')), unorderedEquals(jpopIds));
    expect(map.songIdsOf(MapKind('Pop')), unorderedEquals(otherIds));
    expect(savedParts(), ['Pop---J-pop']);
  });

  test('songs that arrive while it is open change no place; the next opening adds one', () async {
    final (_, close) = await open();
    final [newKpop] = await addSongs(1, style: _kpop);
    final [newJpop] = await addSongs(1, style: _jpop);
    final map = await settledMap();
    expect(map.songIdsByKind.keys, [MapKind('Pop'), MapKind('Pop---J-pop')]);
    expect(map.songIdsOf(MapKind('Pop')), contains(newKpop));
    expect(map.songIdsOf(MapKind('Pop---J-pop')), contains(newJpop));
    expect(savedParts(), ['Pop---J-pop']);

    await close();
    final (next, _) = await open();
    expect(next.songIdsByKind.keys, [
      MapKind('Pop'),
      MapKind('Pop---J-pop'),
      MapKind('Pop---K-pop'),
    ]);
    expect(savedParts(), ['Pop---J-pop', 'Pop---K-pop']);
  });

  test('songs that arrive while the parts are being chosen do not start a second choice', () async {
    final page = container.listen(musicMapProvider, (_, _) {});
    addTearDown(page.close);
    await addSongs(1, style: _kpop);
    await settledMap();
    final writes = settings.writeCount;
    final chosen = savedParts();
    await addSongs(25, style: 'Reggae---Dub');
    await settledMap();
    expect((savedParts(), settings.writeCount), (chosen, writes));
  });

  test('changes that overtake each other while it is open do not start a second choice', () async {
    await open();
    for (var i = 0; i < 6; i++) {
      await addSongs(1, style: _kpop);
      await Future<void>.delayed(const Duration(milliseconds: 6));
    }
    final map = await settledMap();
    expect(map.songIdsByKind.keys, [MapKind('Pop'), MapKind('Pop---J-pop')]);
    expect(savedParts(), ['Pop---J-pop']);
  });

  test('a style fix moves one song between a part and the rest, and changes no place', () async {
    final (before, _) = await open();
    await fixStyle(jpopIds.first, _rest.first);
    final after = await settledMap();
    expect(after.songIdsOf(MapKind('Pop---J-pop')), unorderedEquals(jpopIds.skip(1)));
    expect(after.songIdsOf(MapKind('Pop')), unorderedEquals([...otherIds, jpopIds.first]));
    expect(after.onMapCount, before.onMapCount);

    await db.delete(db.labelFixes).go();
    expect(await settledMap(), before);
  });

  test('saved only on a change', () async {
    final (_, close) = await open();
    await close();
    await open();
    expect(settings.writeCount, 1);
  });

  test('a library without big parts saves nothing', () async {
    await db.delete(db.songAnalysis).go();
    await open();
    expect(settings.writeCount, 0);
  });

  test('while many songs are not analysed the saved parts stay as they are', () async {
    settings.saved[MapPartsStore.partsKey] = ['Pop---K-pop', 'polkaTown'];
    await addSongs(8);
    final (map, _) = await open();
    expect(map.songIdsByKind.keys, [MapKind('Pop'), MapKind('Pop---K-pop')]);
    expect(savedParts(), ['Pop---K-pop', 'polkaTown']);
    expect(settings.writeCount, 0);
  });

  test('songs that could not be analysed hold up no choice', () async {
    final failedIds = (await addSongs(8)).toSet();
    final failed = {
      for (final song in await db.select(db.songs).get())
        if (failedIds.contains(song.id)) song.mediaStoreId,
    };
    final other = containerWith(settings, failed: failed)..listen(musicMapProvider, (_, _) {});
    expect((await settledMap(other)).songIdsByKind.keys, contains(MapKind('Pop---J-pop')));
  });

  test('parts that cannot be saved still show', () async {
    final full = containerWith(_FullDisk());
    full.listen(musicMapProvider, (_, _) {});
    expect((await settledMap(full)).songIdsByKind.keys, contains(MapKind('Pop---J-pop')));
  });

  group('new parts', () {
    final (jpop, kpop) = (MapKind(_jpop), MapKind(_kpop));
    final dub = MapKind('Reggae---Dub');
    Object? seenParts() => settings.saved[MapPartsStore.seenKey];

    /// Opens the map, lets [change] happen to the library, closes it, and gives what was new.
    Future<List<MapKind>> newAtOpening([Future<void> Function()? change]) async {
      final (map, close) = await open();
      if (change != null) {
        await change();
        expect((await settledMap()).newParts, map.newParts);
      }
      await close();
      return map.newParts;
    }

    test('none at the first opening: the whole town is seen, in the same write', () async {
      expect(await newAtOpening(), isEmpty);
      expect(seenParts(), [_jpop]);
      expect(settings.writeCount, 1);
    });

    test('none after a version that did not save them, also with a part added since', () async {
      settings.saved[MapPartsStore.partsKey] = [_jpop, 'Rock---Punk'];
      await addSongs(1, style: _kpop);
      expect(await newAtOpening(), isEmpty);
      expect(seenParts(), [_jpop, 'Rock---Punk', _kpop]);
      expect(await newAtOpening(), isEmpty);
    });

    test('a style with its first place is new at each opening until it is seen', () async {
      await newAtOpening(() => addSongs(1, style: _kpop));
      expect(await newAtOpening(), [kpop]);
      expect(await newAtOpening(), [kpop]);
      await container.read(mapPartsStoreProvider).addSeen([kpop]);
      expect(await newAtOpening(), isEmpty);
    });

    test('the biggest first, and only those with songs', () async {
      late List<int> dubIds;
      await newAtOpening(() async {
        await addSongs(1, style: _kpop);
        dubIds = await addSongs(9, style: 'Reggae---Dub');
      });
      final (map, _) = await open();
      expect(map.newParts, [dub, kpop]);
      for (final id in dubIds) {
        await fixStyle(id, _jpop);
      }
      expect((await settledMap()).newParts, [kpop]);
    });

    test('a style whose place goes and comes back is not new again', () async {
      await newAtOpening();
      settings.saved.remove(MapPartsStore.partsKey);
      container = containerWith(settings);
      final (map, _) = await open();
      expect(map.songIdsByKind.keys, contains(jpop));
      expect(map.newParts, isEmpty);
    });

    test('none before the places can be chosen, and those chosen then are not new', () async {
      final waiting = await addSongs(30);
      Future<void> remove() => (db.delete(db.songs)..where((song) => song.id.isIn(waiting))).go();
      expect(await newAtOpening(remove), isEmpty);
      expect((seenParts(), settings.writeCount), (null, 0));
      expect(await newAtOpening(), isEmpty);
      expect(seenParts(), [_jpop]);
    });

    test('none while many songs are not analysed, also of a part that is not seen', () async {
      settings.saved.addAll({
        MapPartsStore.partsKey: [_kpop],
        MapPartsStore.seenKey: <Object?>[],
      });
      await addSongs(30);
      final (map, _) = await open();
      expect(map.songIdsByKind.keys, contains(kpop));
      expect(map.newParts, isEmpty);
      expect(settings.writeCount, 0);
    });

    test('the first one of a library that had none is new', () async {
      await (db.delete(db.songAnalysis)..where((row) => row.songId.isIn(jpopIds))).go();
      await (db.delete(db.songs)..where((song) => song.id.isIn(jpopIds))).go();
      await addSongs(60, style: 'Reggae');
      expect(await newAtOpening(() => addSongs(20, style: _jpop)), isEmpty);
      expect(seenParts(), isEmpty);
      expect(await newAtOpening(), [jpop]);
    });
  });

  testWidgets('"Try again" after a failed choice chooses; after a good one the places stay', (
    tester,
  ) async {
    var isBroken = true;
    late WidgetRef ref;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            databaseProvider.overrideWithValue(db),
            sharedSettingsStoreProvider.overrideWithValue(settings),
            tuningProvider.overrideWithValue(Tuning(musicMap: shippedMapTuning)),
            librarySongsProvider.overrideWith(
              (ref) => isBroken
                  ? Stream.error(StateError('broken'))
                  : ref.watch(libraryRepositoryProvider).watchLibrarySongs(),
            ),
          ],
          child: Consumer(
            builder: (_, widgetRef, _) {
              ref = widgetRef;
              ref.watch(musicMapProvider);
              return const SizedBox();
            },
          ),
        ),
      );
      Future<void> settle() async {
        for (var i = 0; i < 4; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 40));
          await tester.pump();
        }
      }

      await settle();
      expect(ref.read(musicMapProvider).hasError, isTrue);

      isBroken = false;
      reloadMusicMap(ref);
      await settle();
      expect(
        ref.read(musicMapProvider).value!.songIdsByKind.keys,
        contains(MapKind('Pop---J-pop')),
      );

      await addSongs(1, style: _kpop);
      reloadMusicMap(ref);
      await settle();
      expect(
        ref.read(musicMapProvider).value!.songIdsByKind.keys,
        isNot(contains(MapKind('Pop---K-pop'))),
      );
    });
  });
}
