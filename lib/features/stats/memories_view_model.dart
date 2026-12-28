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
    required this.mostPlayedSongs,
    required this.mostRepeated,
    required this.firstHeardCount,
    required this.firstHeardCovers,
  });

  final int listeningMs;

  /// The most played first, with their plays in the period; as many as Your stats' Top song plays.
  /// Empty when every song played then is gone.
  final List<StatsSong> mostPlayedSongs;

  StatsSong? get mostPlayed => mostPlayedSongs.firstOrNull;

  /// With its plays on that day, 2 or more. Null when no song was played twice on one day.
  final ({StatsSong song, DateTime day})? mostRepeated;

  final int firstHeardCount;

  /// The first [firstHeardCoverCount] of them, the first heard first.
  final List<StatsSong> firstHeardCovers;
}

/// The song played most a year ago today, with its plays on that day, and the note written on it
/// that same day. [queue]: the most played songs of that day, [song] first.
typedef YearAgo = ({DateTime day, StatsSong song, List<StatsSong> queue, SongNote? note});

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
  final top = facts.mostPlayed.take(ref.read(tuningProvider).stats.mostPlayedSongCount);
  final coverIds = facts.firstHeardSongIds.take(firstHeardCoverCount);
  final songs = await playableSongs(library, [
    for (final played in top) played.songId,
    ?facts.mostRepeated?.songId,
    ...coverIds,
  ]);
  final repeated = facts.mostRepeated;
  final repeatedSong = songs.shown(repeated?.songId, repeated?.playCount ?? 0);
  return MemoryPage(
    listeningMs: facts.listeningMs,
    mostPlayedSongs: [for (final played in top) ?songs.shown(played.songId, played.playCount)],
    mostRepeated: repeated == null || repeatedSong == null
        ? null
        : (song: repeatedSong, day: repeated.day),
    firstHeardCount: facts.firstHeardSongIds.length,
    firstHeardCovers: [for (final id in coverIds) ?songs.shown(id, 0)],
  );
});

/// Whether Memories shows. A year ago lies above the album: shown later, it would push it down.
final memoriesReadyProvider = Provider.autoDispose<bool>((ref) {
  final overview = ref.watch(memoriesOverviewProvider);
  if (!overview.hasValue) return overview.hasError;
  final yearAgo = ref.watch(yearAgoProvider);
  return yearAgo.hasValue || yearAgo.hasError;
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

final _yearAgoSongsProvider = FutureProvider.autoDispose<({DateTime day, List<StatsSong> songs})?>((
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

  final top = (await memories.mostPlayedOn(
    day,
  )).take(ref.read(tuningProvider).stats.mostPlayedSongCount);
  final found = await playableSongs(library, [for (final played in top) played.songId]);
  final songs = [for (final played in top) ?found.shown(played.songId, played.playCount)];
  return songs.isEmpty ? null : (day: day, songs: songs);
});

/// "A year ago today", or null: Suzu has plays for less than a year, or no song that is still here
/// was played that day.
final yearAgoProvider = Provider.autoDispose<AsyncValue<YearAgo?>>((ref) {
  final found = ref.watch(_yearAgoSongsProvider);
  final song = found.value?.songs.first;
  final note = song == null ? null : ref.watch(songNoteProvider(song.id)).value;
  return found.whenData((found) {
    if (found == null) return null;
    final isFromThatDay =
        note != null &&
        !note.writtenAt.isBefore(found.day) &&
        note.writtenAt.isBefore(endOfToday(found.day));
    return (
      day: found.day,
      song: found.songs.first,
      queue: found.songs,
      note: isFromThatDay ? note : null,
    );
  });
});
