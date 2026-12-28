import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/app_database.dart';
import '../../data/database/reload_on_table_updates.dart';
import '../../data/logic/memory_periods.dart' show dayAYearAgo, endOfToday;
import '../../data/providers.dart';
import '../../data/repositories/memories_repository.dart';
import '../../data/song_note_providers.dart';
import 'stats_view_model.dart';

export '../../data/repositories/memories_repository.dart'
    show MemoriesOverview, MemoryAge, MemoryPeriod, MemorySpan;

/// How many covers of songs heard for the first time a page shows; the rest is a number.
const int firstHeardCoverCount = 3;

/// One page of Memories. A song whose file is gone is never on it, but its listening time counts.
@immutable
class MemoryPage {
  const MemoryPage({
    required this.listeningMs,
    required this.mostPlayed,
    required this.mostRepeated,
    required this.firstHeardCount,
    required this.firstHeardCovers,
  });

  final int listeningMs;

  /// With its plays in the period. Null when every song played then is gone.
  final StatsSong? mostPlayed;

  /// With its plays on that day, 2 or more. Null when no song was played twice on one day.
  final ({StatsSong song, DateTime day})? mostRepeated;

  final int firstHeardCount;

  /// The first [firstHeardCoverCount] of them, the first heard first.
  final List<StatsSong> firstHeardCovers;
}

/// The song played most a year ago today, with its plays on that day, and the note written on it
/// that same day.
typedef YearAgo = ({DateTime day, StatsSong song, SongNote? note});

/// Which pages Memories has, live. After midnight it is out of date until the next play: the page
/// invalidates it when the app comes back to the front.
final memoriesOverviewProvider = FutureProvider.autoDispose<MemoriesOverview>((ref) {
  final db = ref.watch(databaseProvider);
  reloadOnTableUpdates(ref, db, [db.playEvents, db.songs]);
  return ref.watch(memoriesRepositoryProvider).overview();
});

/// Lets a page load again only for plays that began before its end, so a finished song reloads the
/// current page and no older one.
final _playsBeforeProvider = StreamProvider.autoDispose.family<PlaysMark, DateTime>(
  (ref, end) => ref.watch(memoriesRepositoryProvider).watchPlaysBefore(end),
);

/// One page, loaded while something watches it.
final memoryPageProvider = FutureProvider.autoDispose.family<MemoryPage, MemoryPeriod>((
  ref,
  period,
) async {
  final db = ref.watch(databaseProvider);
  reloadOnTableUpdates(ref, db, [db.songs]);
  final memories = ref.watch(memoriesRepositoryProvider);
  final library = ref.watch(libraryRepositoryProvider);
  await ref.watch(_playsBeforeProvider(period.end).future);

  final facts = await memories.factsOf(period);
  final coverIds = facts.firstHeardSongIds.take(firstHeardCoverCount);
  final songs = await playableSongs(library, [
    ?facts.mostPlayed?.songId,
    ?facts.mostRepeated?.songId,
    ...coverIds,
  ]);
  final repeated = facts.mostRepeated;
  final repeatedSong = songs.shown(repeated?.songId, repeated?.playCount ?? 0);
  return MemoryPage(
    listeningMs: facts.listeningMs,
    mostPlayed: songs.shown(facts.mostPlayed?.songId, facts.mostPlayed?.playCount ?? 0),
    mostRepeated: repeated == null || repeatedSong == null
        ? null
        : (song: repeatedSong, day: repeated.day),
    firstHeardCount: facts.firstHeardSongIds.length,
    firstHeardCovers: [for (final id in coverIds) ?songs.shown(id, 0)],
  );
});

/// The notes written in a period, the last written first, live. Apart from the page, so a changed
/// note loads no plays again.
final memoryNotesProvider = Provider.autoDispose.family<AsyncValue<List<NoteOnSong>>, MemoryPeriod>(
  (ref, period) => ref
      .watch(songNotesProvider)
      .whenData(
        (notes) => [
          for (final written in notes)
            if (period.contains(written.note.writtenAt)) written,
        ],
      ),
);

final _yearAgoSongProvider = FutureProvider.autoDispose<({DateTime day, StatsSong song})?>((
  ref,
) async {
  final db = ref.watch(databaseProvider);
  reloadOnTableUpdates(ref, db, [db.songs]);
  final memories = ref.watch(memoriesRepositoryProvider);
  final library = ref.watch(libraryRepositoryProvider);
  final day = await ref.watch(
    memoriesOverviewProvider.selectAsync(
      (overview) => overview.age == MemoryAge.overAYear ? dayAYearAgo(overview.today) : null,
    ),
  );
  if (day == null || !ref.mounted) return null;
  await ref.watch(_playsBeforeProvider(endOfToday(day)).future);

  final top = await memories.mostPlayedOn(day);
  if (top == null) return null;
  final song = (await playableSongs(library, [top.songId])).shown(top.songId, top.playCount);
  return song == null ? null : (day: day, song: song);
});

/// "A year ago today", or null: Suzu has plays for less than a year, or no song that is still here
/// was played that day.
final yearAgoProvider = Provider.autoDispose<AsyncValue<YearAgo?>>((ref) {
  final found = ref.watch(_yearAgoSongProvider);
  final song = found.value?.song;
  final note = song == null ? null : ref.watch(songNoteProvider(song.id)).value;
  return found.whenData((found) {
    if (found == null) return null;
    final isFromThatDay =
        note != null &&
        !note.writtenAt.isBefore(found.day) &&
        note.writtenAt.isBefore(endOfToday(found.day));
    return (day: found.day, song: found.song, note: isFromThatDay ? note : null);
  });
});
