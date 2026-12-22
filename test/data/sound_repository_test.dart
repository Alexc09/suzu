import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/sound_repository.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';

import 'test_kit.dart';

/// The kept sound data follows songs that are deleted from the phone and brought back, and a load
/// that failed is tried again.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late SoundRepository sound;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FixedClock(DateTime(2026, 3, 1, 15)).asClock),
        tuningProvider.overrideWithValue(const Tuning(mixes: MixTuning(mixCount: 3))),
      ],
    );
    sound = container.read(soundRepositoryProvider);
    ids = await seedSongs(db, [
      for (var i = 0; i < 18; i++) scannedSong(i + 1, artist: 'Artist $i', album: 'Album $i'),
    ]);
    final random = Random(5);
    for (var i = 0; i < ids.length; i++) {
      await seedAnalysis(db, ids[i], embedding: axisEmbedding(i ~/ 6, random, noise: 0.4));
    }
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> setMissing(Iterable<int> songIds, {required bool isMissing}) =>
      container.read(libraryRepositoryProvider).setSongsMissing(songIds, isMissing: isMissing);

  test('deleted songs are not offered, and the list stays full', () async {
    final before = await sound.moreLikeThisQueue(ids[0], 5);
    await setMissing(before, isMissing: true);
    final after = await sound.moreLikeThisQueue(ids[0], 5);
    expect(after, hasLength(5));
    expect(after.toSet().intersection(before.toSet()), isEmpty);
  });

  test('deleted songs leave the similar songs and the analysed count', () async {
    final nearest = [for (final s in await sound.similarSongs(ids[0], 3)) s.songId];
    await setMissing(nearest, isMissing: true);
    final after = [for (final s in await sound.similarSongs(ids[0], 3)) s.songId];
    expect(after, hasLength(3));
    expect(after.toSet().intersection(nearest.toSet()), isEmpty);
    expect(await sound.analysedSongCount(null), ids.length - 3);
    expect(await sound.analysedSongCount(ids), ids.length - 3);
  });

  test('an open More like this sheet drops a song that goes away', () async {
    final subscription = container.listen(moreLikeThisProvider(ids[0]).future, (_, _) {});
    final before = [for (final row in await subscription.read()) row.song.id];
    await setMissing([before.first], isMissing: true);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    // The others keep their places: a new random list would jump under the finger.
    expect([for (final row in await subscription.read()) row.song.id], before.sublist(1));
  });

  test('a song brought back after new results arrived has its similar songs and mix', () async {
    await setMissing([ids[0]], isMissing: true);
    sound.invalidate(); // As after a batch of new results.
    await sound.soundMixes();
    await setMissing([ids[0]], isMissing: false);
    expect(await sound.moreLikeThisQueue(ids[0], 5), hasLength(5));
    expect({for (final mix in await sound.soundMixes()) ...mix.songIds}, ids.toSet());
  });

  test('delete and Undo keep the mixes as they are, so an open mix page stays its mix', () async {
    final mixes = await sound.soundMixes();
    await setMissing([ids[0]], isMissing: true);
    await sound.embeddingMatrix();
    expect(await sound.soundMixes(), same(mixes));
    await setMissing([ids[0]], isMissing: false);
    await sound.embeddingMatrix();
    expect(await sound.soundMixes(), same(mixes));
  });

  test('without changes the data is loaded once', () async {
    final matrix = await sound.embeddingMatrix();
    expect(await sound.embeddingMatrix(), same(matrix));
    expect(await Future.wait([sound.embeddingMatrix(), sound.embeddingMatrix()]), [
      same(matrix),
      same(matrix),
    ]);
  });

  test('a load that failed is tried again at the next request', () async {
    final requests = <String, Future<int> Function()>{
      'More like this': () async => (await sound.moreLikeThisQueue(ids[0], 5)).length,
      'Shuffle by similarity': () => sound.analysedSongCount(null),
      'mixes': () async => (await sound.soundMixes()).length,
    };
    for (final MapEntry(key: name, value: request) in requests.entries) {
      sound.invalidate();
      await db.customStatement('ALTER TABLE song_analysis RENAME TO away');
      await expectLater(request(), throwsA(anything), reason: name);
      await db.customStatement('ALTER TABLE away RENAME TO song_analysis');
      expect(await request(), greaterThan(0), reason: name);
    }
  });

  test('a failed build of the mixes alone is tried again too', () async {
    await sound.embeddingMatrix();
    // Only the mixes read this column.
    await db.customStatement('ALTER TABLE song_analysis RENAME COLUMN mood_happy TO away');
    await expectLater(sound.soundMixes(), throwsA(anything));
    await db.customStatement('ALTER TABLE song_analysis RENAME COLUMN away TO mood_happy');
    expect(await sound.soundMixes(), hasLength(3));
  });
}
