import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/logic/home_mix_pick.dart';
import 'package:music_player/data/logic/kmeans.dart';
import 'package:music_player/data/logic/similarity.dart';
import 'package:music_player/data/logic/sound_mixes.dart';

import 'test_kit.dart';

MixSongInfo info(int songId,
        {String? fileName,
        int durationMs = 200000,
        double dance = 0.5,
        double happy = 0.5,
        double relaxed = 0.5,
        double aggressive = 0.1}) =>
    MixSongInfo(
      songId: songId,
      fileName: fileName ?? 'song $songId.mp3',
      durationMs: durationMs,
      danceability: dance,
      moodHappy: happy,
      moodRelaxed: relaxed,
      moodAggressive: aggressive,
    );

void main() {
  // Three clear groups of 10 songs: ids 0–9 on axis 0, 10–19 on axis 1,
  // 20–29 on axis 2.
  final random = Random(7);
  final threeGroups = EmbeddingMatrix.fromEmbeddings({
    // Noise 0.4 keeps songs in a group below the 0.97 "near-copy" line.
    for (var id = 0; id < 30; id++)
      id: axisEmbedding(id ~/ 10, random, noise: 0.4),
  });
  Map<int, MixSongInfo> calmFirstGroup() => {
        for (var id = 0; id < 30; id++)
          id: id < 10
              ? info(id, dance: 0.1, happy: 0.1, relaxed: 0.9, aggressive: 0)
              : info(id, dance: 0.9, happy: 0.8, relaxed: 0.1, aggressive: 0.5),
      };
  const tuning = MixTuning(mixCount: 3);

  test('energy follows the rule (dance + happy + aggressive)/3 − relaxed/3',
      () {
    expect(info(1, dance: 0.9, happy: 0.6, relaxed: 0.3, aggressive: 0.3).energy,
        closeTo(0.5, 1e-9));
  });

  test('k-means finds the three groups for any seed and repeats per seed',
      () {
    for (var seed = 0; seed < 10; seed++) {
      final a = kMeans(threeGroups,
          groupCount: 3, iterations: 20, random: Random(seed));
      final b = kMeans(threeGroups,
          groupCount: 3, iterations: 20, random: Random(seed));
      expect(a.groupOfRow, b.groupOfRow);
      for (var group = 0; group < 3; group++) {
        final axes = [
          for (var row = 0; row < 30; row++)
            if (a.groupOfRow[row] == group) row ~/ 10,
        ];
        expect(axes.toSet(), hasLength(1), reason: 'seed $seed group $group');
        expect(axes, hasLength(10));
      }
    }
  });

  test('mixes get a mood word and examples, most central first', () {
    final mixes = buildSoundMixes(
        matrix: threeGroups, infoBySongId: calmFirstGroup(), tuning: tuning);
    expect(mixes, hasLength(3));
    final calm = mixes.singleWhere((m) => m.songIds.contains(0));
    expect(calm.mood, MixMood.calm);
    expect(calm.exampleSongIds, hasLength(3));
    expect(calm.exampleSongIds.first, calm.songIds.first);
    expect(mixes.where((m) => m.mood == MixMood.energetic), hasLength(2));
  });

  test('medleys, long files and near-copies are never examples', () {
    final matrix = EmbeddingMatrix.fromEmbeddings({
      1: Float32List.fromList([1, 0, 0]), // centre-most, but a medley
      2: Float32List.fromList([1, 0.01, 0]), // over 10 minutes
      3: Float32List.fromList([1, 0.02, 0]), // first good example
      4: Float32List.fromList([1, 0.021, 0]), // a near-copy of 3
      5: Float32List.fromList([1, 0.5, 0]),
      6: Float32List.fromList([1, -0.5, 0]),
    });
    final infos = {
      1: info(1, fileName: 'Game OST MEDLEY.mp3'),
      2: info(2, durationMs: 601000),
      for (var id = 3; id <= 6; id++) id: info(id),
    };
    final mix = buildSoundMixes(
            matrix: matrix,
            infoBySongId: infos,
            tuning: const MixTuning(mixCount: 1))
        .single;
    // 1 and 2 are closer to the centre than 3, so they were really skipped.
    expect(mix.songIds.indexOf(1), lessThan(mix.songIds.indexOf(3)));
    expect(mix.songIds.indexOf(2), lessThan(mix.songIds.indexOf(3)));
    expect(mix.exampleSongIds.first, 3);
    expect(mix.exampleSongIds, isNot(contains(4)));
    expect(mix.exampleSongIds, isNot(contains(1)));
    expect(mix.exampleSongIds, isNot(contains(2)));
  });

  group('Home pick', () {
    final mixes = buildSoundMixes(
        matrix: threeGroups, infoBySongId: calmFirstGroup(), tuning: tuning);
    int mixOf(int songId) =>
        mixes.singleWhere((m) => m.songIds.contains(songId)).mixIndex;

    HomeMixPick pick({
      List<int> lastPlayed = const [],
      DateTime? now,
      Set<int> shownYesterday = const {},
      int? row1SongId,
      List<int> hidden = const [],
    }) =>
        pickHomeMixes(
          mixes: mixes,
          matrix: threeGroups,
          lastPlayedSongIds: lastPlayed,
          now: now ?? DateTime(2026, 3, 1, 15),
          shownYesterdayMixIndexes: shownYesterday,
          row1SongId: row1SongId,
          tuning: tuning,
          hiddenMixIndexes: hidden,
        );

    List<int> shown(HomeMixPick p) => [for (final s in p.shown) s.mix.mixIndex];

    test('a hidden mix gives its own place to the next one; with none left it is gone', () {
      final [first, second] = shown(pick());
      final third = pick().others.single.mix.mixIndex;
      final one = pick(hidden: [first]);
      expect(shown(one), [third, second]);
      expect(one.others, isEmpty);
      expect(one.hidden.single.mix.mixIndex, first);
      final two = pick(hidden: [second, first]);
      expect(shown(two), [third]);
      expect([for (final s in two.hidden) s.mix.mixIndex], [second, first]);
      expect(shown(pick(hidden: [first, second, third])), isEmpty);
    });

    test('closest to recent listening comes first; 2 shown, rest kept', () {
      final p = pick(lastPlayed: [12, 13, 25]);
      expect(shown(p).first, mixOf(12));
      expect(p.shown, hasLength(2));
      expect(p.others, hasLength(1));
    });

    test('Row 1\'s mix is skipped', () {
      final p = pick(lastPlayed: [12, 13], row1SongId: 12);
      expect(shown(p), isNot(contains(mixOf(12))));
      expect([for (final s in p.others) s.mix.mixIndex], contains(mixOf(12)));
    });

    test('after 22:00 calm +0.1 and energetic −0.1; not at 21:59', () {
      final day = pick(now: DateTime(2026, 3, 1, 21, 59));
      final night = pick(now: DateTime(2026, 3, 1, 22));
      double scoreOf(HomeMixPick p, int index) =>
          [...p.shown, ...p.others].singleWhere((s) => s.mix.mixIndex == index).score;
      expect(scoreOf(day, mixOf(0)), 0);
      expect(scoreOf(night, mixOf(0)), closeTo(0.1, 1e-9));
      expect(scoreOf(night, mixOf(15)), closeTo(-0.1, 1e-9));
      expect(shown(night).first, mixOf(0));
    });

    test('night runs past midnight until 06:00', () {
      double scoreOf(HomeMixPick p, int index) =>
          [...p.shown, ...p.others].singleWhere((s) => s.mix.mixIndex == index).score;
      expect(scoreOf(pick(now: DateTime(2026, 3, 2, 0, 30)), mixOf(0)),
          closeTo(0.1, 1e-9));
      expect(scoreOf(pick(now: DateTime(2026, 3, 2, 5, 59)), mixOf(0)),
          closeTo(0.1, 1e-9));
      expect(scoreOf(pick(now: DateTime(2026, 3, 2, 6)), mixOf(0)), 0);
    });

    test('a mix below minSongs is in no list, even when it scores best or was hidden', () {
      final tiny = SoundMix(
        mixIndex: 9,
        songIds: const [12],
        centre: threeGroups.row(threeGroups.rowOf(12)),
        energyMean: 0.5,
        mood: MixMood.energetic,
        exampleSongIds: const [12],
      );
      HomeMixPick pickWith(int minSongs, {List<int> hidden = const []}) => pickHomeMixes(
            mixes: [tiny, ...mixes],
            matrix: threeGroups,
            lastPlayedSongIds: const [12],
            now: DateTime(2026, 3, 1, 15),
            shownYesterdayMixIndexes: const {},
            row1SongId: null,
            tuning: MixTuning(mixCount: 3, minSongs: minSongs),
            hiddenMixIndexes: hidden,
          );
      expect(shown(pickWith(1)).first, 9);
      final p = pickWith(2);
      expect(shown(p), isNot(contains(9)));
      expect(p.shown, hasLength(2));
      expect([for (final s in p.others) s.mix.mixIndex], isNot(contains(9)));
      expect(pickWith(1, hidden: [9]).hidden, hasLength(1));
      expect(pickWith(2, hidden: [9]).hidden, isEmpty);
    });

    test('shown yesterday costs 0.15', () {
      final p = pick(lastPlayed: [12], shownYesterday: {mixOf(12)});
      final scored = [...p.shown, ...p.others]
          .singleWhere((s) => s.mix.mixIndex == mixOf(12));
      final fresh = [...pick(lastPlayed: [12]).shown]
          .singleWhere((s) => s.mix.mixIndex == mixOf(12));
      expect(scored.score, closeTo(fresh.score - 0.15, 1e-9));
    });
  });
}
