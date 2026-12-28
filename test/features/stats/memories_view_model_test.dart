import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/features/stats/memories_view_model.dart';

import '../../data/test_kit.dart';

void main() {
  const minuteMs = Duration.millisecondsPerMinute;
  late AppDatabase db;
  late FixedClock clock;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    clock = FixedClock(DateTime(2026, 12, 6, 15));
    container = dataTestContainer(db, clock: clock.asClock);
    ids = await seedSongs(db, [for (var i = 1; i <= 5; i++) scannedSong(i)]);
  });
  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> play(int song, DateTime at, {int times = 1, int playedMs = seedPlayedMs}) async {
    for (var i = 0; i < times; i++) {
      await seedPlay(db, ids[song], at.add(Duration(minutes: 5 * i)), playedMs: playedMs);
    }
  }

  /// Long enough for a change in the database to reach every provider that follows it.
  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 60));

  Future<MemoriesOverview> overview() async {
    final open = container.listen(memoriesOverviewProvider, (_, _) {});
    final result = await container.read(memoriesOverviewProvider.future);
    open.close();
    return result;
  }

  MemoryPeriod month(int year, int month) => MemoryPeriod.monthOf(DateTime(year, month));

  /// Opens [period] and counts how often it is loaded.
  ({ProviderSubscription<AsyncValue<MemoryPage>> page, int Function() loads}) open(
    MemoryPeriod period,
  ) {
    var loads = 0;
    final page = container.listen(memoryPageProvider(period), (_, next) {
      if (next is AsyncData && !next.isLoading) loads++;
    });
    return (page: page, loads: () => loads);
  }

  group('which pages', () {
    test('none without plays, with only skips, or with only wrong dates', () async {
      Future<void> expectNone() async {
        final memories = await overview();
        expect(memories.age, MemoryAge.noPlays);
        expect(memories.periods, isEmpty);
        expect(memories.firstPlayAt, isNull);
      }

      await expectNone();
      await play(0, DateTime(2026, 12, 5), playedMs: 3000);
      await expectNone();
      await play(0, DateTime(2026, 12, 7));
      await play(0, DateTime(1970, 1, 2));
      await expectNone();
    });

    test('weeks in the first month', () async {
      await play(0, DateTime(2026, 11, 24, 10));
      await play(0, DateTime(2026, 12, 6, 14));
      final memories = await overview();
      expect(memories.age, MemoryAge.underAMonth);
      final [thisWeek, firstWeek] = memories.periods;
      expect(thisWeek, MemoryPeriod.weekOf(DateTime(2026, 11, 30)));
      expect(firstWeek, MemoryPeriod.weekOf(DateTime(2026, 11, 23)));
      expect((memories.isSoFar(thisWeek), memories.isFirst(thisWeek)), (true, false));
      expect((memories.isSoFar(firstWeek), memories.isFirst(firstWeek)), (false, true));
    });

    test('months after that, without those that have no plays', () async {
      await play(0, DateTime(2026, 8, 31, 23, 59, 59));
      await play(0, DateTime(2026, 10, 1));
      await play(0, DateTime(2026, 12, 7));
      final memories = await overview();
      expect(memories.age, MemoryAge.months);
      expect(memories.periods, [month(2026, 10), month(2026, 8)]);
    });

    test('an open overview follows new plays', () async {
      container.listen(memoriesOverviewProvider, (_, _) {});
      expect((await container.read(memoriesOverviewProvider.future)).periods, isEmpty);
      await play(0, DateTime(2026, 12, 6, 14));
      await settle();
      expect((await container.read(memoriesOverviewProvider.future)).periods, hasLength(1));
    });
  });

  group('one page', () {
    Future<MemoryPage> load(MemoryPeriod period) {
      open(period);
      return container.read(memoryPageProvider(period).future);
    }

    test('its songs, their counts and its listening time', () async {
      await play(0, DateTime(2026, 10, 3, 9));
      await play(1, DateTime(2026, 11, 28, 9), times: 3);
      await play(0, DateTime(2026, 11, 2, 9), times: 2);
      await play(0, DateTime(2026, 11, 20, 9), times: 2);
      await play(2, DateTime(2026, 11, 5, 9));
      await play(3, DateTime(2026, 11, 6, 9));
      await play(4, DateTime(2026, 11, 7, 9), playedMs: 3000);
      await play(4, DateTime(2026, 11, 30, 23, 59, 59));
      final page = await load(month(2026, 11));
      expect((page.mostPlayed!.id, page.mostPlayed!.playCount), (ids[0], 4));
      final repeated = page.mostRepeated!;
      expect((repeated.song.id, repeated.song.playCount), (ids[1], 3));
      expect(repeated.day, DateTime(2026, 11, 28));
      expect(page.firstHeardCount, 4);
      expect([for (final song in page.firstHeardCovers) song.id], [ids[2], ids[3], ids[1]]);
      // The last play goes on after midnight: only its first second is November's.
      expect(page.listeningMs, 9 * seedPlayedMs + 3000 + 1000);
    });

    test('hears the end of a song that began before midnight of its first day', () async {
      await play(0, DateTime(2026, 10, 31, 23, 58), playedMs: 5 * minuteMs);
      final page = await load(month(2026, 11));
      expect(page.listeningMs, 3 * minuteMs);
      expect(page.mostPlayed, isNull);
      expect(page.firstHeardCount, 0);
    });

    test('with only a song that is gone it has its time and no songs', () async {
      await play(0, DateTime(2026, 11, 3), times: 2);
      await markMissing(db, [ids[0]]);
      expect((await overview()).periods, [MemoryPeriod.monthOf(DateTime(2026, 11))]);
      final page = await load(month(2026, 11));
      expect(page.listeningMs, 2 * seedPlayedMs);
      expect((page.mostPlayed, page.mostRepeated, page.firstHeardCount), (null, null, 0));
    });
  });

  group('open pages load again', () {
    late List<({ProviderSubscription<AsyncValue<MemoryPage>> page, int Function() loads})> pages;
    List<int> loads() => [for (final page in pages) page.loads()];
    int? topCount(int page) => pages[page].page.read().value?.mostPlayed?.playCount;

    setUp(() async {
      await play(0, DateTime(2026, 10, 3));
      await play(0, DateTime(2026, 11, 3));
      await play(0, DateTime(2026, 12, 3));
      pages = [
        for (final number in [10, 11, 12]) open(month(2026, number)),
      ];
      await settle();
      expect(loads(), [1, 1, 1]);
    });

    test('a finished song: only the current one, each time', () async {
      for (final expected in [2, 3]) {
        await container
            .read(playHistoryRepositoryProvider)
            .recordPlay(songId: ids[0], playedMs: seedPlayedMs, outcome: PlayOutcome.completed);
        await settle();
        expect(loads(), [1, 1, expected]);
        expect(topCount(2), expected);
      }
    });

    test('a play of an old month that is saved late: that month and the later ones', () async {
      await play(0, DateTime(2026, 11, 9));
      await settle();
      expect(loads(), [1, 2, 2]);
      expect(topCount(1), 2);
    });

    test('plays taken away, as Undo of a restore does', () async {
      await (db.delete(
        db.playEvents,
      )..where((e) => e.startedAt.equals(DateTime(2026, 10, 3)))).go();
      await settle();
      expect(loads(), [2, 2, 2]);
      expect(topCount(0), isNull);
      expect(pages[1].page.read().value!.firstHeardCount, 1);
    });

    test('a song that is gone', () async {
      await markMissing(db, [ids[0]]);
      await settle();
      expect(topCount(0), isNull);
    });

    test('a note: no page, only the notes of its month', () async {
      final november = container.listen(memoryNotesProvider(month(2026, 11)), (_, _) {});
      final december = container.listen(memoryNotesProvider(month(2026, 12)), (_, _) {});
      List<String> words(ProviderSubscription<AsyncValue<List<NoteOnSong>>> notes) => [
        for (final written in notes.read().requireValue) written.note.words,
      ];
      final notes = container.read(songNotesRepositoryProvider);
      clock.now = DateTime(2026, 11, 30, 23, 59, 59);
      await notes.save(ids[0], 'By the sea');
      clock.now = DateTime(2026, 12, 6);
      await notes.save(ids[1], 'In the hills');
      await settle();
      expect(
        [words(november), words(december)],
        [
          ['By the sea'],
          ['In the hills'],
        ],
      );
      await notes.save(ids[0], 'By the lake');
      await settle();
      expect(
        [words(november), words(december)],
        [
          ['By the lake'],
          ['In the hills'],
        ],
      );
      expect(loads(), [1, 1, 1]);
    });
  });

  group('a year ago today', () {
    Future<YearAgo?> yearAgo() async {
      final open = container.listen(yearAgoProvider, (_, _) {});
      await settle();
      return open.read().requireValue;
    }

    Future<void> note(int song, DateTime writtenAt) => db
        .into(db.songNotes)
        .insertOnConflictUpdate(
          SongNotesCompanion.insert(
            songId: Value(ids[song]),
            words: 'Rain all day',
            writtenAt: writtenAt,
          ),
        );

    test('the song played most that day, and its note only from that day', () async {
      await play(0, DateTime(2025, 10, 14));
      await play(1, DateTime(2025, 12, 6, 9), times: 2);
      await play(2, DateTime(2025, 12, 7), times: 5);
      await note(1, DateTime(2025, 12, 6, 22));
      final found = (await yearAgo())!;
      expect(found.day, DateTime(2025, 12, 6));
      expect((found.song.id, found.song.playCount), (ids[1], 2));
      expect(found.note!.words, 'Rain all day');

      await note(1, DateTime(2025, 12, 7));
      expect((await yearAgo())!.note, isNull);

      // The next day, once the page asks again.
      clock.now = DateTime(2026, 12, 7, 8);
      container.invalidate(memoriesOverviewProvider);
      expect((await yearAgo())!.song.id, ids[2]);
    });

    test('nothing without a play that day, or under a year', () async {
      await play(0, DateTime(2025, 12, 6, 16));
      clock.now = DateTime(2026, 12, 5);
      expect(await yearAgo(), isNull);
      clock.now = DateTime(2026, 12, 8);
      container.invalidate(memoriesOverviewProvider);
      expect((await container.read(memoriesOverviewProvider.future)).age, MemoryAge.overAYear);
      expect(await yearAgo(), isNull);
    });

    test('on 29 February it is 28 February', () async {
      clock.now = DateTime(2028, 2, 29, 12);
      await play(0, DateTime(2027, 2, 1));
      await play(1, DateTime(2027, 2, 28, 20));
      final found = (await yearAgo())!;
      expect((found.day, found.song.id), (DateTime(2027, 2, 28), ids[1]));
    });
  });
}
