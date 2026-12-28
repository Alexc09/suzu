import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/features/stats/memories_view_model.dart';
import 'package:music_player/features/stats/stats_library.dart';
import 'package:music_player/features/stats/stats_page.dart';
import 'package:music_player/features/stats/stats_seams.dart';
import 'package:music_player/features/stats/stats_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../../platform/platform_test_kit.dart';
import 'memories_test_kit.dart';

/// Your stats with made-up songs and their notes in a real database.
class YourNotesKit {
  YourNotesKit(this.tester);

  final WidgetTester tester;
  final AppDatabase db = inMemoryDatabase();
  final FixedClock clock = FixedClock(DateTime(2026, 12, 6, 12));
  final FakePlayerService player = FakePlayerService();
  late final SongNotesRepository notes = SongNotesRepository(db, clock.asClock);
  late final List<int> ids;
  final List<({List<int> songIds, String listName, int startIndex})> plays = [];

  static const titles = ['Made-up Kites', 'Made-up Garden', 'Made-up Window'];

  /// Opens the page. [written], [playing]: [seed].
  Future<void> open({
    List<(String, DateTime)?> written = const [],
    int? playing,
    List<NoteOnSong>? madeUpNotes,
    MemoriesOverview? overview,
    Completer<MemoriesOverview>? hold,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    await seed(written: written, playing: playing);
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: overrides(madeUpNotes: madeUpNotes, overview: overview, hold: hold),
        child: themedApp(const StatsPage(), brightness: brightness, textScale: textScale),
      ),
    );
    await settle();
  }

  /// The songs and the notes, without the page. [written] is the note and its day for each of
  /// [titles]. [playing] is the song that plays: an index of [titles], or an id below zero for
  /// another app's file.
  Future<void> seed({List<(String, DateTime)?> written = const [], int? playing}) async {
    addTearDown(_close);
    await tester.runAsync(() async {
      ids = await seedSongs(db, [
        for (final (i, title) in titles.indexed)
          scannedSong(i + 1, title: title, artist: 'Made-up Band'),
      ]);
      for (final (i, note) in written.indexed) {
        if (note == null) continue;
        clock.now = note.$2;
        await notes.save(ids[i], note.$1);
      }
      clock.now = DateTime(2026, 12, 6, 12);
      if (playing != null) await play(playing);
    });
  }

  List<Override> overrides({
    List<NoteOnSong>? madeUpNotes,
    MemoriesOverview? overview,
    Completer<MemoriesOverview>? hold,
  }) => [
    databaseProvider.overrideWithValue(db),
    clockProvider.overrideWithValue(clock.asClock),
    songNotesRepositoryProvider.overrideWithValue(notes),
    if (madeUpNotes != null) songNotesProvider.overrideWith((ref) => Stream.value(madeUpNotes)),
    playerServiceProvider.overrideWithValue(player),
    libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
    statsListeningProvider.overrideWith((ref) => Completer<StatsListening>().future),
    statsLibraryProvider.overrideWith((ref) async => _library),
    aiEnabledProvider.overrideWithValue(false),
    memoriesOverviewProvider.overrideWith(
      (ref) async => hold != null
          ? await hold.future
          : overview ?? madeUpOverview(age: MemoryAge.noPlays, periods: const []),
    ),
    memoryPageProvider.overrideWith((ref, period) async => madeUpPage()),
    yearAgoProvider.overrideWithValue(const AsyncData(null)),
    statsPlaySongsProvider.overrideWithValue(
      (songIds, {required listName, startIndex = 0, source = ListSource.other}) =>
          plays.add((songIds: songIds, listName: listName, startIndex: startIndex)),
    ),
  ];

  static const _library = StatsLibrary(
    songCount: 3,
    analysedCount: 0,
    vocalsCount: 0,
    instrumentalCount: 0,
    topStyles: [],
    moods: [],
    topLanguages: [],
  );

  Future<void> play(int index) =>
      player.setQueue([queueItem(index < 0 ? index : ids[index])], playWhenReady: false);

  /// Lets the database answer, and sheets and messages come and go.
  Future<void> settle() async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> tap(Finder what) async {
    await tester.tap(what);
    await settle();
  }

  Future<void> show(Finder what) async {
    await tester.scrollUntilVisible(what, 200, scrollable: find.byType(Scrollable).first);
    await settle();
  }

  Future<void> _close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(db.close);
    player.dispose();
  }
}
