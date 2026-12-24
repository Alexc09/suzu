import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/features/now_playing/now_playing_host.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/models.dart';

import '../../data/test_kit.dart';

/// Shared setup for the Now playing tests: made-up songs, a player with no real timers, and a
/// host that records what Now playing asked of it.

/// Made-up titles. Song 1 is the seed, songs 2–8 sit 10°, 20° … 70° away from it, so their
/// closeness to song 1 is cos(10°) ≈ 0.98, cos(20°) ≈ 0.94 … cos(70°) ≈ 0.34.
const List<String> madeUpTitles = [
  'Paper Lanterns',
  'Glass River',
  'Quiet Harbour',
  'Night Market',
  'Slow Tide',
  'Moon Pool',
  'Dust Road',
  'Iron Gate',
];

/// The angle of song number [index] (0-based) from the seed, in radians.
double angleOf(int index) => index * 10 * pi / 180;

/// A 2-number embedding at [index] × 10°.
Float32List arcEmbedding(int index) =>
    Float32List.fromList([cos(angleOf(index)), sin(angleOf(index))]);

/// An in-memory database with [madeUpTitles], each by a different made-up artist. Songs listed
/// in [analysed] (0-based indexes) get an analysis on the arc. Returns the song ids in order.
Future<(AppDatabase, List<int>)> nowPlayingDatabase({
  Iterable<int> analysed = const [0, 1, 2, 3, 4, 5, 6, 7],
}) async {
  final db = inMemoryDatabase();
  final ids = await seedSongs(db, [
    for (var i = 0; i < madeUpTitles.length; i++)
      scannedSong(
        i + 1,
        title: madeUpTitles[i],
        artist: 'Made-Up Artist ${i + 1}',
        album: 'Made-Up Album ${i + 1}',
        durationMs: 200000 + i * 1000,
      ),
  ]);
  for (final i in analysed) {
    await seedAnalysis(db, ids[i], embedding: arcEmbedding(i));
  }
  return (db, ids);
}

/// A queue item for a seeded song.
QueueItem queueItem(int songId, {String title = 'Song', int durationMs = 200000}) => QueueItem(
  songId: songId,
  mediaStoreId: songId,
  uri: 'content://media/external/audio/media/$songId',
  title: title,
  artist: 'Made-Up Artist',
  album: 'Made-Up Album',
  durationMs: durationMs,
);

/// A fake player whose ticks never fire, so no real timer runs in a test.
FakePlayerService idlePlayer({DateTime Function()? now}) =>
    FakePlayerService(periodicTimer: (period, onTick) => _IdleTimer(), now: now);

class _IdleTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// Records every call Now playing makes on its host.
class RecordingNowPlayingHost implements NowPlayingHost {
  int chooseShuffleCount = 0;
  int tapShuffleCount = 0;
  final List<List<int>> playAllNextCalls = [];
  final List<(int, {int positionMs})> playSongFromCalls = [];
  int openQueueCount = 0;
  int openEffectsCount = 0;
  final List<(int, LabelField)> wrongTagCalls = [];
  final List<(int, TagFamily, String?)> wrongFamilyCalls = [];
  final List<(int, TagFamily)> undoFamilyCalls = [];

  @override
  Future<void> chooseShuffle(BuildContext context) async => chooseShuffleCount++;

  @override
  Future<void> tapShuffle() async => tapShuffleCount++;

  @override
  Future<void> playAllNext(List<int> songIds) async => playAllNextCalls.add(songIds);

  @override
  Future<void> playSongFrom(int songId, {required int positionMs}) async =>
      playSongFromCalls.add((songId, positionMs: positionMs));

  @override
  void openQueue(BuildContext context) => openQueueCount++;

  int openPlayingListCount = 0;

  @override
  void openPlayingList(BuildContext context) => openPlayingListCount++;

  @override
  void openEffects(BuildContext context) => openEffectsCount++;

  int openLevellingCount = 0;

  @override
  void openLevelling(BuildContext context) => openLevellingCount++;

  int openChordSettingsCount = 0;

  @override
  Future<void> openChordSettings(BuildContext context) async => openChordSettingsCount++;

  @override
  Widget wrongTagView(
    BuildContext sheetContext,
    int songId,
    LabelField field, {
    required VoidCallback onClose,
  }) {
    wrongTagCalls.add((songId, field));
    return TextButton(onPressed: onClose, child: const Text(fakeFixViewBack));
  }

  @override
  Widget wrongFamilyTagView(
    BuildContext sheetContext,
    int songId,
    TagFamily family, {
    required VoidCallback onClose,
    String? tappedTag,
  }) {
    wrongFamilyCalls.add((songId, family, tappedTag));
    return TextButton(onPressed: onClose, child: const Text(fakeFixViewBack));
  }

  @override
  void undoFamilyFix(BuildContext context, int songId, TagFamily family) =>
      undoFamilyCalls.add((songId, family));
}

/// The button of the fake "Wrong tag?" views, which goes back to Song info.
const String fakeFixViewBack = 'fake fix view: back';
