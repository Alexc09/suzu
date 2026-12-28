import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/features/stats/memories_section.dart';
import 'package:music_player/features/stats/memories_view_model.dart';
import 'package:music_player/features/stats/stats_seams.dart';
import 'package:music_player/features/stats/stats_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';

/// Memories with made-up songs, for widget tests.

StatsSong madeUpSong(int id, String title, int plays) => StatsSong(
  id: id,
  mediaStoreId: 100 + id,
  title: title,
  artist: 'Made-up Band',
  playCount: plays,
);

NoteOnSong madeUpNote(int songId, String title, String words, DateTime writtenAt) => (
  note: SongNote(songId: songId, words: words, writtenAt: writtenAt),
  song: Song(
    id: songId,
    mediaStoreId: 100 + songId,
    path: '/storage/$songId.mp3',
    relativePath: 'Music/',
    fileName: '$songId.mp3',
    title: title,
    artist: 'Made-up Band',
    album: 'Made-up Album',
    albumArtist: 'Made-up Band',
    albumId: 1,
    durationMs: 200000,
    sizeBytes: 4000000,
    mimeType: 'audio/mpeg',
    dateAddedSec: 1700000000,
    dateModifiedSec: 1700000000,
    isMissing: false,
  ),
);

/// The month [back] months before December 2026.
MemoryPeriod monthBack(int back) => MemoryPeriod.monthOf(DateTime(2026, 12 - back));

/// The week [back] weeks before the one of Sunday 6 December 2026.
MemoryPeriod weekBack(int back) => MemoryPeriod.weekOf(DateTime(2026, 12, 6 - 7 * back));

MemoriesOverview madeUpOverview({
  required MemoryAge age,
  required List<MemoryPeriod> periods,
  DateTime? today,
}) => MemoriesOverview(
  age: age,
  today: today ?? DateTime(2026, 12, 6),
  periods: periods,
  firstPlayAt: periods.isEmpty ? null : periods.last.firstDay.add(const Duration(days: 1)),
);

MemoriesOverview monthsOverview(int count, {MemoryAge age = MemoryAge.months}) =>
    madeUpOverview(age: age, periods: [for (var i = 0; i < count; i++) monthBack(i)]);

MemoryPage madeUpPage({
  int hours = 9,
  int minutes = 0,
  List<StatsSong>? mostPlayed,
  StatsSong? repeated,
  DateTime? repeatedOn,
  int firstHeardCount = 2,
}) => MemoryPage(
  listeningMs: Duration(hours: hours, minutes: minutes).inMilliseconds,
  mostPlayedSongs:
      mostPlayed ?? [madeUpSong(1, 'Made-up Kites', 11), madeUpSong(2, 'Made-up Garden', 4)],
  mostRepeated: repeated == null
      ? null
      : (song: repeated, day: repeatedOn ?? DateTime(2026, 12, 5)),
  firstHeardCount: firstHeardCount,
  firstHeardCovers: [
    for (var i = 0; i < firstHeardCount && i < firstHeardCoverCount; i++)
      madeUpSong(20 + i, 'Made-up New $i', 0),
  ],
);

/// What the providers of Memories give. Change a field and invalidate the provider, or bring the
/// app back to the front, to change it while the page is open.
class MadeUpMemories {
  MadeUpMemories({required this.overview, this.pageOf, this.notes = const [], this.yearAgo});

  MemoriesOverview overview;
  MemoryPage Function(MemoryPeriod period)? pageOf;
  List<NoteOnSong> notes;
  YearAgo? yearAgo;

  /// While set, a page that loads waits for it.
  Completer<void>? hold;

  /// The periods that are loaded now, and every load so far.
  final Set<MemoryPeriod> open = {};
  final List<MemoryPeriod> loads = [];
  int overviewLoads = 0;
  final List<({List<int> songIds, String listName, int startIndex})> plays = [];

  List<Override> get overrides => [
    memoriesOverviewProvider.overrideWith((ref) async {
      overviewLoads++;
      return overview;
    }),
    memoryPageProvider.overrideWith((ref, period) async {
      open.add(period);
      loads.add(period);
      ref.onDispose(() => open.remove(period));
      await hold?.future;
      return pageOf?.call(period) ?? madeUpPage();
    }),
    memoryNotesProvider.overrideWith(
      (ref, period) => AsyncData([
        for (final written in notes)
          if (period.contains(written.note.writtenAt)) written,
      ]),
    ),
    yearAgoProvider.overrideWith((ref) => AsyncData(yearAgo)),
    libraryServiceProvider.overrideWithValue(FakeLibraryService(isPermissionGranted: true)),
    statsPlaySongsProvider.overrideWithValue(
      (songIds, {required listName, startIndex = 0, source = ListSource.other}) =>
          plays.add((songIds: songIds, listName: listName, startIndex: startIndex)),
    ),
  ];

  Widget app(
    Widget child, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool disableAnimations = false,
  }) => ProviderScope(
    retry: (_, _) => null,
    overrides: overrides,
    child: themedApp(
      child,
      brightness: brightness,
      textScale: textScale,
      disableAnimations: disableAnimations,
    ),
  );

  Widget section({
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool disableAnimations = false,
    ValueChanged<NoteOnSong>? onNote,
  }) => app(
    SafeArea(
      child: SingleChildScrollView(child: MemoriesSection(onNote: onNote)),
    ),
    brightness: brightness,
    textScale: textScale,
    disableAnimations: disableAnimations,
  );
}
