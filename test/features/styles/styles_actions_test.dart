import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/styles/styles_providers.dart';
import 'package:music_player/features/styles/styles_state.dart';

import '../../data/full_phone.dart';
import '../../data/test_kit.dart';

void main() {
  late FullPhone phone;
  late AppDatabase db;
  late List<int> songIds;
  const kpop = LabelKey(LabelKind.style, 'Pop---K-pop');
  const ambient = LabelKey(LabelKind.style, 'Electronic---Ambient');

  setUp(() async {
    phone = FullPhone();
    db = phone.database;
    songIds = await seedSongs(db, [
      scannedSong(1),
      scannedSong(2),
      scannedSong(3),
    ]);
    final random = Random(1);
    await seedAnalysis(db, songIds[0], embedding: axisEmbedding(0, random));
    await seedAnalysis(db, songIds[1], embedding: axisEmbedding(0, random));
  });
  tearDown(() => db.close());

  /// A container whose default pins were already set on an earlier day,
  /// unless [isFirstOpen].
  ProviderContainer newContainer({bool isFirstOpen = false}) =>
      ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          sharedSettingsStoreProvider.overrideWithValue(
            InMemorySettingsStore({
              if (!isFirstOpen) DefaultPinsSeeder.isSeededKey: true,
            }),
          ),
        ],
      );

  Future<StylesState> freshState() {
    final container = newContainer();
    addTearDown(container.dispose);
    return container.read(stylesStateProvider.future);
  }

  StylesActions actions() {
    final container = newContainer();
    addTearDown(container.dispose);
    return StylesActions(db, container.read(labelsRepositoryProvider), freshState);
  }

  test('the first open pins the default labels the library has', () async {
    final first = newContainer(isFirstOpen: true);
    addTearDown(first.dispose);
    final state = await first.read(stylesStateProvider.future);
    expect(state.pinned, [kpop]);
  });

  test('a full phone at Hide: the pin that was taken away first is back', () async {
    await actions().pin(kpop);
    phone.isFullForNewRows = true;
    await expectLater(actions().hide(kpop), throwsException);
    final state = await freshState();
    expect(state.pinned, [kpop]);
    expect(state.hiddenFixIdsByLabel, isEmpty);
  });

  test('a full phone at Pin of a hidden label: it is still hidden', () async {
    await actions().hide(kpop);
    phone.isFullForNewRows = true;
    await expectLater(actions().pin(kpop), throwsException);
    final state = await freshState();
    expect(state.pinned, isEmpty);
    expect(state.hiddenFixIdsByLabel.keys, [kpop]);
  });

  test('counts labels after fixes', () async {
    final state = await freshState();
    expect(state.countOf(kpop), 2);
  });

  test(
    '"Not K-pop" takes one song out, lists it as removed, and Undo puts it back',
    () async {
      final undo = await actions().removeSong(songIds[0], kpop);
      var state = await freshState();
      expect(state.songIdsOf(kpop), [songIds[1]]);
      expect(state.removedByLabel[kpop]!.single.songId, songIds[0]);
      undo();
      await Future<void>.delayed(Duration.zero);
      state = await freshState();
      expect(state.songIdsOf(kpop), [songIds[0], songIds[1]]);
    },
  );

  test(
    'hiding a pinned label unpins it; Undo shows it again in its old place',
    () async {
      final a = actions();
      await a.pin(kpop);
      await a.pin(ambient);
      final undo = await a.hide(kpop);
      var state = await freshState();
      expect(state.isHidden(kpop), isTrue);
      expect(state.pinned, [ambient]);
      undo();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      state = await freshState();
      expect(state.isHidden(kpop), isFalse);
      expect(state.pinned, [kpop, ambient]);
    },
  );

  test('pinning a hidden label shows it again', () async {
    final a = actions();
    await a.hide(kpop);
    await a.pin(kpop);
    final state = await freshState();
    expect(state.isHidden(kpop), isFalse);
    expect(state.isPinned(kpop), isTrue);
  });
}
