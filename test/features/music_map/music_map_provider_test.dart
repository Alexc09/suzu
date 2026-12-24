import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/long_mix.dart';
import 'package:music_player/data/music_map/map_kind.dart';
import 'package:music_player/data/music_map/music_map.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/music_map/music_map_provider.dart';
import 'package:music_player/shared/song_lists/library_tags.dart';

import '../../data/test_kit.dart';
import '../analysis_fakes.dart';

/// Songs 0–2: bright pop, 3: loud rock, 4: not analysed, 5: a long mix that is not analysed.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late ProviderContainer container;
  late List<int> ids;
  late bool isSoundDataAsked;
  late FakeAnalysis analysis;
  final random = Random(1);

  Future<void> analyse(int id, String style) => seedAnalysis(
    db,
    id,
    embedding: axisEmbedding(0, random),
    styles: [(style, 0.6)],
    danceability: 0.9,
    moodHappy: 0.9,
    moodRelaxed: 0.1,
  );

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [
      for (var i = 1; i <= 5; i++) scannedSong(i),
      scannedSong(6, title: 'Study mix', durationMs: const Duration(hours: 1).inMilliseconds),
    ]);
    for (final id in ids.take(3)) {
      await analyse(id, 'Pop---J-pop');
    }
    await analyse(ids[3], 'Rock---Punk');
    isSoundDataAsked = false;
    analysis = FakeAnalysis();
    container = ProviderContainer(
      overrides: [
        ...analysis.overrides,
        databaseProvider.overrideWithValue(db),
        soundRepositoryProvider.overrideWith((ref) {
          isSoundDataAsked = true;
          throw StateError('the map needs no sound data');
        }),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<MusicMap> settledMap() async {
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final map = await container.read(musicMapProvider.future);
    return map!;
  }

  Future<void> fix(int id, LabelField field, LabelFixAction action, String? value) => db
      .into(db.labelFixes)
      .insert(
        LabelFixesCompanion.insert(
          songId: Value(id),
          field: field,
          action: action,
          value: Value(value),
          createdAt: DateTime(2026),
        ),
      );

  test('kinds, not yet and long mixes', () async {
    container.listen(musicMapProvider, (_, _) {});
    final map = await settledMap();
    expect(map.songIdsByKind.keys, [MapKind('Pop'), MapKind('Rock')]);
    expect(map.songIdsOf(MapKind('Pop')), unorderedEquals(ids.take(3)));
    expect(map.notYetSongIds, [ids[4]]);
    expect(map.mixSongIds, [ids[5]]);
    expect((map.onMapCount, map.mappableCount), (4, 5));
  });

  test('a song that could not be analysed is not one that is still to come', () async {
    await db.customStatement('UPDATE songs SET media_store_id = media_store_id + 1000');
    analysis.failedSongs = {
      for (final song in await db.select(db.songs).get())
        if (song.id == ids[4] || song.id == ids[0]) song.mediaStoreId,
    };
    container.listen(musicMapProvider, (_, _) {});
    final map = await settledMap();
    expect(map.failedSongIds, [ids[4]], reason: 'the other one has tags');
    expect(map.notYetSongIds, isEmpty);
    expect(map.mappableCount, 4);
  });

  test('delete and Undo, change after change', () async {
    container.listen(musicMapProvider, (_, _) {});
    final before = await settledMap();
    final library = container.read(libraryRepositoryProvider);
    for (final gone in [ids[3], ids[0], ids[5]]) {
      await library.setSongsMissing([gone], isMissing: true);
      final without = await settledMap();
      expect(without.mappableCount + without.mixSongIds.length, 5);
      expect(without, isNot(before));
      await library.setSongsMissing([gone], isMissing: false);
      expect(await settledMap(), before);
    }
  });

  test('a tag fix moves that song only, and taking it back returns it', () async {
    container.listen(musicMapProvider, (_, _) {});
    final before = await settledMap();
    await fix(ids[0], LabelField.style, LabelFixAction.clear, null);
    await fix(ids[0], LabelField.style, LabelFixAction.set, 'Jazz---Bop');
    final after = await settledMap();
    expect(after.songIdsOf(MapKind('Jazz')), [ids[0]]);
    expect(after.songIdsOf(MapKind('Pop')), unorderedEquals([ids[1], ids[2]]));
    expect(after.songIdsOf(MapKind('Rock')), [ids[3]]);

    await db.delete(db.labelFixes).go();
    expect(await settledMap(), before);
  });

  test('a new analysis puts the song on the map; "one piece" makes a mix a song', () async {
    container.listen(musicMapProvider, (_, _) {});
    await settledMap();
    await analyse(ids[4], 'Classical---Baroque');
    expect((await settledMap()).songIdsOf(MapKind('Classical')), [ids[4]]);

    await fix(ids[5], LabelField.longFile, LabelFixAction.set, LongFileValue.onePiece);
    final map = await settledMap();
    expect(map.mixSongIds, isEmpty);
    expect(map.notYetSongIds, [ids[5]]);
  });

  test('a play reorders the map the next time it opens, not while it is open', () async {
    final open = container.listen(musicMapProvider, (_, _) {});
    final before = (await settledMap()).songIdsOf(MapKind('Pop'));
    final last = before.last;
    await seedPlay(db, last, DateTime(2026, 5));
    // Something else reloads the map meanwhile.
    await fix(ids[3], LabelField.vocals, LabelFixAction.clear, null);
    expect((await settledMap()).songIdsOf(MapKind('Pop')), before);

    open.close();
    await Future<void>.delayed(Duration.zero);
    container.listen(musicMapProvider, (_, _) {});
    expect((await settledMap()).songIdsOf(MapKind('Pop')), [last, before[0], before[1]]);
  });

  test('with the AI features off there is no map, and no tags are loaded', () async {
    var isTagsLoaded = false;
    final off = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        aiEnabledProvider.overrideWithValue(false),
        libraryTagsProvider.overrideWith((ref) {
          isTagsLoaded = true;
          throw StateError('the tags are not needed');
        }),
      ],
    );
    addTearDown(off.dispose);
    off.listen(musicMapProvider, (_, _) {});
    expect(await off.read(musicMapProvider.future), isNull);
    expect(isTagsLoaded, isFalse);
  });

  test('it does not touch the sound data', () async {
    container.listen(musicMapProvider, (_, _) {});
    expect((await settledMap()).onMapCount, 4);
    expect(isSoundDataAsked, isFalse);
  });

  test('the songs of one kind, in the order of the map', () async {
    final listening = container.listen(mapSongsOfKindProvider(MapKind('Pop')), (_, _) {});
    final map = await settledMap();
    expect([for (final s in listening.read()) s.song.id], map.songIdsOf(MapKind('Pop')));
    expect(listening.read().map((s) => s.plays), everyElement(0));
  });
}
