import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/default_pins.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/styles/label_page.dart';
import 'package:music_player/features/styles/style_song.dart';
import 'package:music_player/features/styles/styles_providers.dart';
import 'package:music_player/features/styles/styles_state.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../analysis_fakes.dart';

/// An open style page follows the library: edited tags, songs that go and come back, and the
/// number at "Removed by you".
void main() {
  const kpop = LabelKey(LabelKind.style, 'Pop---K-pop');
  late AppDatabase db;
  late List<int> ids;
  late ProviderContainer container;

  setUpAll(loadAppFonts);
  setUp(() => db = inMemoryDatabase());
  tearDown(() => db.close());

  Future<void> settle(WidgetTester tester, {void Function()? onFrame}) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump(const Duration(milliseconds: 100));
      onFrame?.call();
    }
  }

  /// Opens the K-pop page on [songCount] analysed songs, "Song 01", "Song 02" …
  Future<void> open(WidgetTester tester, {required int songCount}) async {
    usePhoneWindow(tester);
    await tester.runAsync(() async {
      ids = await seedSongs(db, [
        for (var i = 1; i <= songCount; i++) scannedSong(i, title: 'Song ${'$i'.padLeft(2, '0')}'),
      ]);
      final random = Random(1);
      for (final id in ids) {
        await seedAnalysis(db, id, embedding: axisEmbedding(0, random));
      }
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...FakeAnalysis(runningProgress(songCount, songCount)).overrides,
          databaseProvider.overrideWithValue(db),
          libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
          playerServiceProvider.overrideWithValue(FakePlayerService()),
          sharedSettingsStoreProvider.overrideWithValue(
            InMemorySettingsStore({DefaultPinsSeeder.isSeededKey: true}),
          ),
        ],
        child: themedApp(const LabelPage(labelKey: kpop), disableAnimations: true),
      ),
    );
    await settle(tester);
    container = ProviderScope.containerOf(tester.element(find.byType(LabelPage)));
  }

  Future<void> edit(WidgetTester tester, int songId, SongsCompanion row) async {
    await tester.runAsync(
      () => container.read(libraryRepositoryProvider).updateSongRows({songId: row}),
    );
    await settle(tester);
  }

  Future<void> setMissing(WidgetTester tester, List<int> songIds, {required bool isMissing}) async {
    await tester.runAsync(
      () =>
          container.read(libraryRepositoryProvider).setSongsMissing(songIds, isMissing: isMissing),
    );
    await settle(tester);
  }

  Future<void> takeOut(WidgetTester tester, int songId) async {
    await tester.runAsync(() => container.read(stylesActionsProvider).removeSong(songId, kpop));
    await settle(tester);
  }

  List<StyleSongRow> rows(WidgetTester tester) =>
      tester.widgetList<StyleSongRow>(find.byType(StyleSongRow)).toList();

  testWidgets('new tags, length and Android id show at once, edit after edit', (tester) async {
    await open(tester, songCount: 3);
    expect([for (final row in rows(tester)) row.song.title], ['Song 01', 'Song 02', 'Song 03']);

    await edit(
      tester,
      ids[0],
      const SongsCompanion(title: Value('Zebra Lane'), artist: Value('New Artist')),
    );
    expect([for (final row in rows(tester)) row.song.title], ['Song 02', 'Song 03', 'Zebra Lane']);
    expect(rows(tester).last.song.artist, 'New Artist');

    await edit(
      tester,
      ids[1],
      const SongsCompanion(durationMs: Value(61000), mediaStoreId: Value(77)),
    );
    expect(rows(tester).first.song.durationMs, 61000);
    expect(rows(tester).first.song.mediaStoreId, 77);
  });

  testWidgets('a title edited on a page above shows after going back', (tester) async {
    await open(tester, songCount: 3);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    navigator.push(MaterialPageRoute<void>(builder: (_) => const Text('Edit tags')));
    await settle(tester);
    expect(find.byType(StyleSongRow), findsNothing);

    await edit(tester, ids[0], const SongsCompanion(title: Value('Zebra Lane')));
    navigator.pop();
    await settle(tester, onFrame: () => expect(find.byType(ListSkeleton), findsNothing));
    expect([for (final row in rows(tester)) row.song.title], ['Song 02', 'Song 03', 'Zebra Lane']);
  });

  testWidgets('a song under "Removed by you" shows its new title too', (tester) async {
    await open(tester, songCount: 3);
    await takeOut(tester, ids[0]);
    await edit(tester, ids[0], const SongsCompanion(title: Value('Zebra Lane')));
    expect(tester.widget<RemovedSongRow>(find.byType(RemovedSongRow)).song.title, 'Zebra Lane');
  });

  testWidgets('a change never shows the loading rows and keeps the scroll place', (tester) async {
    await open(tester, songCount: 60);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await settle(tester);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final place = scroll.pixels;
    expect(place, greaterThan(1000));

    void isStill() {
      expect(find.byType(ListSkeleton), findsNothing);
      expect(find.byType(StyleSongRow), findsWidgets);
      expect(scroll.pixels, place);
    }

    Future<void> change(Future<void> Function() write) async {
      await tester.runAsync(write);
      await settle(tester, onFrame: isStill);
    }

    final library = container.read(libraryRepositoryProvider);
    await change(
      () => library.updateSongRows({ids[40]: const SongsCompanion(title: Value('Song 41 b'))}),
    );
    await change(() => container.read(stylesActionsProvider).removeSong(ids[41], kpop));
    await change(() => library.setSongsMissing([ids[42]], isMissing: true));
    await change(() => library.setSongsMissing([ids[42]], isMissing: false));
  });

  testWidgets('"Removed by you" counts only songs on the phone, and Undo brings them back', (
    tester,
  ) async {
    await open(tester, songCount: 2);
    await takeOut(tester, ids[0]);
    await takeOut(tester, ids[1]);
    expect(find.text('2 songs'), findsOneWidget);
    expect(find.byType(RemovedSongRow), findsNWidgets(2));

    await setMissing(tester, [ids[0]], isMissing: true);
    expect(find.text('1 song'), findsOneWidget);
    expect(find.byType(RemovedSongRow), findsOneWidget);
    expect(find.text('You took them all out. Put any back below.'), findsOneWidget);

    await setMissing(tester, [ids[1]], isMissing: true);
    expect(find.text('Removed by you'), findsNothing);
    expect(find.text('You took them all out. Put any back below.'), findsNothing);

    await setMissing(tester, ids, isMissing: false);
    expect(find.text('2 songs'), findsOneWidget);
    expect(find.byType(RemovedSongRow), findsNWidgets(2));
    expect(rows(tester), isEmpty, reason: 'both are still taken out of K-pop');
  });
}
