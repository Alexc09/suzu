import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/home/home_host.dart';
import 'package:music_player/features/home/home_state.dart';
import 'package:music_player/features/home/home_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../data/settings/full_settings_store.dart';
import '../../data/test_kit.dart';
import '../../platform/platform_test_kit.dart';
import 'home_test_kit.dart';

/// Smaller than the defaults (10, 20, 10, 8, 8, 30, 600), so a test that passes proves the
/// view model reads them.
const _tuning = Tuning(
  mixes: MixTuning(mixCount: 3, maxExampleSeconds: 300),
  home: HomeTuning(
    recentlyPlayedCount: 2,
    favouritesCount: 2,
    mostPlayedCount: 2,
    moreLikeCount: 3,
    mixStripSongCount: 4,
    mixStripMaxSongSeconds: 300,
  ),
);

const _groupNames = ['Harbour Lights', 'Neon Orchard', 'Velvet Static'];
const _songsPerGroup = 12;
const _longMs = 400000; // over mixStripMaxSongSeconds (300 s)
const _shortMs = 200000;

void main() {
  late AppDatabase db;
  late FixedClock clock;
  late FakeHomeHost host;
  late FakeLibraryService library;
  late InMemorySettingsStore settings;

  /// Song ids per sound group (group g sits on embedding axis g), and two songs with no tags.
  late List<List<int>> groups;
  late List<int> unanalysed;

  setUp(() {
    db = inMemoryDatabase();
    clock = FixedClock(DateTime(2026, 3, 15, 15));
    host = FakeHomeHost();
    library = FakeLibraryService(isPermissionGranted: true);
    settings = InMemorySettingsStore();
    groups = [];
    unanalysed = [];
  });
  tearDown(() => db.close());

  ProviderContainer container({Tuning tuning = _tuning, bool isAiOn = true}) {
    final timers = ManualTimers();
    final c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock.asClock),
        core.clockProvider.overrideWithValue(_CoreClock(clock)),
        tuningProvider.overrideWithValue(tuning),
        libraryServiceProvider.overrideWithValue(library),
        playerServiceProvider.overrideWithValue(FakePlayerService(periodicTimer: timers.create)),
        homeHostProvider.overrideWithValue(host),
        aiEnabledProvider.overrideWithValue(isAiOn),
        sharedSettingsStoreProvider.overrideWithValue(settings),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  /// Three sound groups of 12 songs (every odd one 400 s long) plus two songs with no tags.
  Future<void> seedLibrary() async {
    final random = Random(7);
    var mediaStoreId = 1;
    for (var g = 0; g < _groupNames.length; g++) {
      final ids = await seedSongs(db, [
        for (var i = 0; i < _songsPerGroup; i++)
          scannedSong(
            mediaStoreId++,
            title: '${_groupNames[g]} ${i + 1}',
            durationMs: i.isOdd ? _longMs : _shortMs,
          ),
      ]);
      for (final id in ids) {
        final isCalm = g == 0;
        await seedAnalysis(
          db,
          id,
          embedding: axisEmbedding(g, random, noise: 0.4),
          danceability: isCalm ? 0.1 : 0.9,
          moodHappy: isCalm ? 0.1 : 0.8,
          moodRelaxed: isCalm ? 0.9 : 0.1,
          moodAggressive: isCalm ? 0 : 0.5,
          // The two energetic groups have their own style, so their titles can differ.
          styles: switch (g) {
            1 => const [('Electronic---Trance', 0.6)],
            2 => const [('Electronic---House', 0.6)],
            _ => const [],
          },
        );
      }
      groups.add(ids);
    }
    unanalysed = await seedSongs(db, [
      scannedSong(mediaStoreId++, title: 'Quiet Attic 1'),
      scannedSong(mediaStoreId++, title: 'Quiet Attic 2'),
    ]);
  }

  Future<void> play(
    ProviderContainer c,
    int songId,
    int hour,
    int minute, {
    bool skipped = false,
  }) => c
      .read(playHistoryRepositoryProvider)
      .recordPlay(
        songId: songId,
        playedMs: 60000,
        outcome: skipped ? PlayOutcome.skipped : PlayOutcome.completed,
        startedAt: DateTime(2026, 3, 15, hour, minute),
      );

  /// A (group 0) 3 plays, B (group 1) 2, C (group 2) 1, then the untagged song skipped last.
  /// Distinct songs newest first: untagged, C, B, A.
  Future<({int a, int b, int c, int untagged})> seedHistory(ProviderContainer c) async {
    final a = groups[0][0], b = groups[1][0], cSong = groups[2][0], untagged = unanalysed[0];
    await play(c, a, 9, 0);
    await play(c, a, 9, 10);
    await play(c, a, 9, 20);
    await play(c, b, 10, 0);
    await play(c, b, 10, 10);
    await play(c, cSong, 11, 0);
    await play(c, untagged, 12, 0, skipped: true);
    return (a: a, b: b, c: cSong, untagged: untagged);
  }

  Future<HomeState> load(ProviderContainer c) => c.read(homeViewModelProvider.future);

  test('no songs → hasNoSongs and empty rows', () async {
    final state = await load(container());
    expect(state.hasNoSongs, isTrue);
    expect(state.songCount, 0);
    expect(state.recentlyPlayed, isEmpty);
    expect(state.mixRows, isEmpty);
  });

  test('music access off → hasMusicAccess false; songs still counted', () async {
    await seedLibrary();
    library.isPermissionGranted = false;
    final state = await load(container());
    expect(state.hasMusicAccess, isFalse);
    expect(state.hasNoSongs, isFalse);
  });

  test('recently played is newest first and capped by recentlyPlayedCount', () async {
    await seedLibrary();
    final c = container();
    final played = await seedHistory(c);
    final state = await load(c);
    // 4 distinct songs were played; the tuned cap is 2 (the default would show all 4).
    expect([for (final s in state.recentlyPlayed) s.id], [played.untagged, played.c]);
    expect(state.recentlyPlayed.first.title, 'Quiet Attic 1');
    expect(state.hasHistory, isTrue);
  });

  test('favourites are capped by favouritesCount; favouriteCount counts them all', () async {
    await seedLibrary();
    final c = container();
    final favourites = c.read(favouritesRepositoryProvider);
    for (final (minute, id) in [(1, groups[0][2]), (2, groups[1][2]), (3, groups[2][2])]) {
      clock.now = DateTime(2026, 3, 15, 14, minute);
      await favourites.addFavourite(id);
    }
    final state = await load(c);
    expect([for (final s in state.favourites) s.id], [groups[2][2], groups[1][2]]);
    expect(state.favouriteCount, 3);
  });

  test('most played this month has play counts, skips not counted, capped', () async {
    await seedLibrary();
    final c = container();
    final played = await seedHistory(c);
    final state = await load(c);
    expect(
      [for (final p in state.mostPlayed) (p.song.id, p.playCount)],
      [(played.a, 3), (played.b, 2)],
    );
  });

  test('no history → hasHistory false, mixReason library, no Row 1', () async {
    await seedLibrary();
    final state = await load(container());
    expect(state.hasHistory, isFalse);
    expect(state.mixReason, MixReasonKind.library);
    expect(state.mostPlayed, isEmpty);
    expect(state.moreLikeRow, isNull);
    expect(state.mixRows, hasLength(2)); // mixes still show, picked from the library
  });

  test('folderCount counts folders as Library › Folders does, the root included', () async {
    await seedSongs(db, [
      scannedSong(901, relativePath: 'Music/Anime/OST/'),
      scannedSong(902, relativePath: 'Music/Anime/OST/'),
      scannedSong(903, relativePath: 'Music/Piano/'),
      scannedSong(904, relativePath: 'Music/'),
    ]);
    final state = await load(container());
    expect(state.folderCount, 3);
  });

  test(
    'on a full phone, where the shown mixes can not be saved, Home shows all the same',
    () async {
      await seedLibrary();
      settings = FullSettingsStore()..isFull = true;
      final c = container();
      await seedHistory(c);

      final state = await load(c);

      expect(state.mixRows, isNotEmpty);
      expect(state.recentlyPlayed, isNotEmpty);
    },
  );

  test('Row 1 seeds from the newest played song with sound tags', () async {
    await seedLibrary();
    final c = container();
    final played = await seedHistory(c);
    final state = await load(c);
    final row = state.moreLikeRow!;
    // The untagged song was played last, so the seed is the one before it.
    expect(row.seed.id, played.c);
    expect(row.songs, hasLength(_tuning.home.moreLikeCount));
    for (final song in row.songs) {
      expect(groups[2], contains(song.id), reason: '${song.title} sounds close to the seed');
      expect(song.id, isNot(played.c));
    }
    expect(state.analysedSongCount, 36);
    expect(state.songCount, 38);
    expect(state.mixReason, MixReasonKind.recentListening);
  });

  test(
    'an energetic mix row gets its style word (another mix is energetic too); calm gets none',
    () async {
      await seedLibrary();
      final c = container();
      await seedHistory(c);
      final state = await load(c);
      final mixes = await c.read(soundRepositoryProvider).soundMixes();
      int mixOf(int songId) => mixes.singleWhere((m) => m.songIds.contains(songId)).mixIndex;
      final byIndex = {for (final row in state.mixRows) row.mixIndex: row};
      expect(byIndex[mixOf(groups[1].first)]!.styleWord, 'Trance');
      expect(byIndex[mixOf(groups[0].first)]!.styleWord, isNull);
    },
  );

  test('mix rows: host names, strips skip long songs and stop at mixStripSongCount', () async {
    await seedLibrary();
    final c = container();
    await seedHistory(c);
    final state = await load(c);
    final mixes = await c.read(soundRepositoryProvider).soundMixes();
    final titleById = <int, String>{
      for (var g = 0; g < groups.length; g++)
        for (var i = 0; i < _songsPerGroup; i++) groups[g][i]: '${_groupNames[g]} ${i + 1}',
    };

    expect(state.mixRows, hasLength(2)); // MixTuning.homeMixCount default
    expect(state.mixCount, 3);
    // Row 1's mix (group 2) is not repeated as a mix row.
    expect(state.mixRows.expand((r) => r.songs).where((s) => groups[2].contains(s.id)), isEmpty);

    var skippedLongSongs = 0;
    for (final row in state.mixRows) {
      final mix = mixes.singleWhere((m) => m.mixIndex == row.mixIndex);
      expect(row.names, [
        for (final id in mix.exampleSongIds) FakeHomeHost.shortName(titleById[id]!),
      ]);
      expect(row.songCount, _songsPerGroup);
      final strip = [for (final s in row.songs) s.id];
      expect(strip, hasLength(_tuning.home.mixStripSongCount));
      expect(strip.take(mix.exampleSongIds.length), mix.exampleSongIds);
      final longIds = {
        for (var g = 0; g < groups.length; g++)
          for (var i = 1; i < _songsPerGroup; i += 2) groups[g][i],
      };
      expect(strip.where(longIds.contains), isEmpty, reason: 'mix ${row.mixIndex} strip');
      // Long songs the mix ranks before the strip's last song were really skipped.
      final lastPosition = mix.songIds.indexOf(strip.last);
      skippedLongSongs += mix.songIds.take(lastPosition).where(longIds.contains).length;
    }
    expect(skippedLongSongs, greaterThan(0), reason: 'the skip rule must have had work to do');
  });

  test('Home saves which mixes it showed, for tomorrow\'s "shown yesterday" penalty', () async {
    await seedLibrary();
    final c = container();
    await seedHistory(c);
    final state = await load(c);
    clock.now = DateTime(2026, 3, 16, 15);
    expect(await c.read(shownMixesStoreProvider).shownYesterday(), {
      for (final row in state.mixRows) row.mixIndex,
    });
  });

  test('late at night with history → recentListeningLateNight', () async {
    await seedLibrary();
    clock.now = DateTime(2026, 3, 15, 23);
    final c = container();
    await seedHistory(c);
    final state = await load(c);
    expect(state.mixReason, MixReasonKind.recentListeningLateNight);
  });

  test(
    'a few songs that only make mixes under minSongs → no mixes and nothing to see all of',
    () async {
      final ids = await seedSongs(db, [
        for (var i = 0; i < 5; i++) scannedSong(i + 1, title: 'Paper Boat ${i + 1}'),
      ]);
      final random = Random(7);
      for (var i = 0; i < ids.length; i++) {
        await seedAnalysis(db, ids[i], embedding: axisEmbedding(i, random, noise: 0.1));
      }
      final state = await load(container(tuning: const Tuning()));
      expect(state.analysedSongCount, 5);
      expect(state.mixRows, isEmpty);
      expect(state.mixCount, 0);
    },
  );

  test('only long mixes are analysed → analysedSongCount 0: none of them is on the map', () async {
    final [mixId, songId] = await seedSongs(db, [
      scannedSong(1, title: 'Study mix', durationMs: const Duration(hours: 1).inMilliseconds),
      scannedSong(2, title: 'Quiet Attic'),
    ]);
    final random = Random(7);
    await seedAnalysis(db, mixId, embedding: axisEmbedding(0, random));
    expect((await load(container())).analysedSongCount, 0);
    await seedAnalysis(db, songId, embedding: axisEmbedding(0, random));
    expect((await load(container())).analysedSongCount, 1);
  });

  test('AI off → no AI rows and analysedSongCount 0', () async {
    await seedLibrary();
    final c = container(isAiOn: false);
    await seedHistory(c);
    final state = await load(c);
    expect(state.analysedSongCount, 0);
    expect(state.moreLikeRow, isNull);
    expect(state.mixRows, isEmpty);
    expect(state.mixCount, 0);
    expect(host.namedTitles, isEmpty);
    expect(state.recentlyPlayed, isNotEmpty); // listening rows stay
  });

  test('play() hands the row ids, start index and list name to the host', () async {
    await seedLibrary();
    final c = container();
    final played = await seedHistory(c);
    final state = await load(c);
    await c
        .read(homeViewModelProvider.notifier)
        .play(state.recentlyPlayed, 1, 'Calm', source: ListSource.mix);
    expect(host.playCalls, hasLength(1));
    expect(host.playCalls.single.songIds, [played.untagged, played.c]);
    expect(host.playCalls.single.startIndex, 1);
    expect(host.playCalls.single.listName, 'Calm');
  });

  test('a new favourite reloads Home', () async {
    await seedLibrary();
    final c = container();
    final reloaded = Completer<HomeState>();
    c.listen(homeViewModelProvider, (_, next) {
      final value = next.value;
      if (value != null && value.favourites.isNotEmpty && !reloaded.isCompleted) {
        reloaded.complete(value);
      }
    });
    expect((await load(c)).favourites, isEmpty);

    await c.read(favouritesRepositoryProvider).addFavourite(groups[1][4]);
    final state = await reloaded.future.timeout(const Duration(seconds: 5));
    expect([for (final s in state.favourites) s.id], [groups[1][4]]);
    expect(state.favouriteCount, 1);
  });
  group('mix title names', () {
    List<String> names(List<String> titles) => [
      for (final title in titles)
        if (title.trim().isNotEmpty) title,
    ];

    test('come from the examples', () {
      expect(
        mixRowNames(
          names,
          exampleTitles: ['Silver Kite', 'Amber Road'],
          otherTitles: ['Glass Rivers'],
        ),
        ['Silver Kite', 'Amber Road'],
      );
    });

    test('come from the other strip songs when no example gives a name', () {
      expect(mixRowNames(names, exampleTitles: ['', ' '], otherTitles: ['Glass Rivers']), [
        'Glass Rivers',
      ]);
    });
  });
}

/// The core clock reading the test's [FixedClock], so changing `clock.now` moves both clocks.
class _CoreClock implements core.Clock {
  _CoreClock(this._clock);

  final FixedClock _clock;

  @override
  DateTime now() => _clock.now;
}
