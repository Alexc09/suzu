import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/embedding_codec.dart';
import 'package:music_player/data/logic/similarity.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/sound_repository.dart';

import 'test_kit.dart';

/// The sound data is read in steps of 250 songs in a background isolate, and let go when memory is
/// short.
void main() {
  late AppDatabase db;
  late ProviderContainer container;
  late SoundRepository sound;

  setUp(() {
    db = inMemoryDatabase();
    container = dataTestContainer(db);
    sound = container.read(soundRepositoryProvider);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// [count] songs with made-up embeddings, by song id. The eleventh is all zeros.
  Future<Map<int, Float32List>> seedLibrary(int count, {int size = embeddingSize}) async {
    final random = Random(3);
    final ids = await seedSongs(db, [for (var i = 0; i < count; i++) scannedSong(i + 1)]);
    final embeddings = <int, Float32List>{
      for (final (i, id) in ids.indexed)
        id: Float32List.fromList([
          for (var k = 0; k < size; k++) i == 10 ? 0 : random.nextDouble() * 4 - 2,
        ]),
    };
    // Not in id order: the rows must still be.
    for (final id in ids.reversed) {
      await seedAnalysis(db, id, embedding: embeddings[id]!);
    }
    return embeddings;
  }

  test('several steps give exactly the rows of one load, without the missing songs', () async {
    final embeddings = await seedLibrary(520);
    final missing = embeddings.keys.where((id) => id % 7 == 0).toList();
    await container.read(libraryRepositoryProvider).setSongsMissing(missing, isMissing: true);
    missing.forEach(embeddings.remove);

    final matrix = await sound.embeddingMatrix();
    final expected = EmbeddingMatrix.fromEmbeddings(embeddings);
    expect(matrix.songIds, expected.songIds);
    expect(matrix.dimensions, embeddingSize);
    expect(matrix.values, expected.values);
    expect(matrix.songIds.every(matrix.contains), isTrue);
  });

  test('a library without results has empty sound data', () async {
    await seedSongs(db, [scannedSong(1)]);
    final matrix = await sound.embeddingMatrix();
    expect((matrix.songCount, matrix.dimensions, matrix.values.length), (0, 0, 0));
  });

  test('embeddings of different lengths are an error, also in different steps', () async {
    await seedLibrary(260, size: 4);
    final [id] = await seedSongs(db, [scannedSong(1000)]);
    await seedAnalysis(db, id, embedding: Float32List(3));
    await expectLater(sound.embeddingMatrix(), throwsArgumentError);
  });

  test('a builder with room to spare gives only the rows it got', () {
    final builder = EmbeddingMatrixBuilder(5)
      ..add(2, Float32List.fromList([3, 4]))
      ..add(9, Float32List.fromList([0, 0]));
    final matrix = builder.build();
    expect(matrix.songIds, [2, 9]);
    expect(matrix.values, Float32List.fromList([0.6, 0.8, 0, 0]));
  });

  test('released sound data that is still used is shared, not loaded again', () async {
    await seedLibrary(20, size: 8);
    final matrix = await sound.embeddingMatrix();
    final mixes = await sound.soundMixes();
    sound.releaseMemory();
    expect(await sound.embeddingMatrix(), same(matrix));
    expect(await sound.soundMixes(), same(mixes));
    // Kept again after that request, so it can be released again.
    sound.releaseMemory();
    sound.releaseMemory();
    expect(await sound.embeddingMatrix(), same(matrix));
  });

  test('new results after a release are loaded', () async {
    await seedLibrary(20, size: 8);
    final matrix = await sound.embeddingMatrix();
    sound.releaseMemory();
    sound.invalidate();
    final loaded = await sound.embeddingMatrix();
    expect(loaded, isNot(same(matrix)));
    expect(loaded.values, matrix.values);
  });

  test('a song that goes away after a release leaves the sound data', () async {
    final embeddings = await seedLibrary(20, size: 8);
    final matrix = await sound.embeddingMatrix();
    sound.releaseMemory();
    final gone = embeddings.keys.first;
    await container.read(libraryRepositoryProvider).setSongsMissing([gone], isMissing: true);
    expect(matrix.contains(gone), isTrue);
    expect((await sound.embeddingMatrix()).songIds, matrix.songIds.sublist(1));
  });

  test('a release while the data loads starts no second load', () async {
    await seedLibrary(300);
    var isLoaded = false;
    final requests = [sound.embeddingMatrix().whenComplete(() => isLoaded = true)];
    while (!isLoaded) {
      sound.releaseMemory();
      requests.add(sound.embeddingMatrix());
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(requests.length, greaterThan(2));
    expect((await Future.wait(requests)).toSet(), hasLength(1));
  });
}
