import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/styles/styles_providers.dart';
import 'package:music_player/features/styles/styles_state.dart';

import '../../data/test_kit.dart';

/// Songs deleted from the phone (marked missing) leave the Styles lists at once, and come back
/// with Undo, every time (not only on the first change).
void main() {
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

  Future<int> kpopCount() async {
    final state = await container.read(stylesStateProvider.future);
    return state.countByLabel[const LabelKey(LabelKind.style, 'Pop---K-pop')] ?? 0;
  }

  Future<void> setMissing(List<int> songIds, bool isMissing) async {
    await container.read(libraryRepositoryProvider).setSongsMissing(songIds, isMissing: isMissing);
    await Future<void>.delayed(const Duration(milliseconds: 30));
  }

  test('a deleted song leaves its style and comes back, change after change', () async {
    container.listen(stylesStateProvider, (_, _) {});
    expect(await kpopCount(), 3);
    expect((await container.read(stylesStateProvider.future)).songCount, 3);

    await setMissing([ids[0]], true);
    expect(await kpopCount(), 2);
    await setMissing([ids[0]], false);
    expect(await kpopCount(), 3);
    await setMissing([ids[1], ids[2]], true);
    expect(await kpopCount(), 1);
    expect((await container.read(stylesStateProvider.future)).songCount, 1);
  });
}
