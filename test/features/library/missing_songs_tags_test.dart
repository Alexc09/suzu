import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library/library_providers.dart';
import 'package:music_player/features/tag_fixes/wrong_tag_data.dart';

import '../../data/test_kit.dart';

/// Songs deleted from the phone (marked missing) leave the Filter sheet's tags and the
/// "Wrong tag?" sheet's counts at once, and come back with Undo, every time (not only on the
/// first change).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [for (var i = 0; i < 3; i++) scannedSong(i + 1)]);
    final random = Random(1);
    for (final id in ids) {
      await seedAnalysis(db, id, embedding: axisEmbedding(0, random));
    }
    container = ProviderContainer(overrides: [databaseProvider.overrideWithValue(db)]);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> setMissing(List<int> songIds, bool isMissing) async {
    await container.read(libraryRepositoryProvider).setSongsMissing(songIds, isMissing: isMissing);
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }

  test('the Filter sheet\'s tags follow deletes and Undos, change after change', () async {
    container.listen(libraryTagsProvider, (_, _) {});
    Future<int> tagged() async =>
        (await container.read(libraryTagsProvider.future)).analysedSongCount;
    expect(await tagged(), 3);

    await setMissing([ids[0]], true);
    expect(await tagged(), 2);
    await setMissing([ids[0]], false);
    expect(await tagged(), 3);
    await setMissing([ids[1], ids[2]], true);
    expect(await tagged(), 1);
  });

  test('the "Wrong tag?" style counts follow deletes and Undos, change after change', () async {
    final provider = wrongTagDataProvider(ids[0]);
    container.listen(provider, (_, _) {});
    Future<int> kpop() async =>
        (await container.read(provider.future)).songCountByStyle['Pop---K-pop'] ?? 0;
    expect(await kpop(), 3);

    await setMissing([ids[1]], true);
    expect(await kpop(), 2);
    await setMissing([ids[1]], false);
    expect(await kpop(), 3);
    await setMissing([ids[1], ids[2]], true);
    expect(await kpop(), 1);
  });
}
