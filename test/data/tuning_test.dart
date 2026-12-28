import 'dart:convert';

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/config/tuning_loader.dart';

void main() {
  group('content of assets/config/tuning.json', () {
    final text = File(Tuning.assetPath).readAsStringSync();

    test('has no problems', () {
      expect(Tuning.parse(text).problems, isEmpty);
    });

    test('matches the decided numbers', () {
      final t = Tuning.parse(text).tuning;
      expect(t.moreLikeThis.seedWeight, 0.5);
      expect(t.moreLikeThis.lastSongWeight, 0.5);
      expect(t.mixes.mixCount, 8);
      expect(t.mixes.maxExampleSeconds, 600);
      expect(t.mixes.duplicateSimilarity, 0.97);
      expect(t.mixes.lateNightStartHour, 22);
      expect(t.mixes.lateNightEndHour, 6);
      expect(t.mixes.lateNightCalmBonus, 0.1);
      expect(t.mixes.lateNightEnergeticPenalty, 0.1);
      expect(t.mixes.shownYesterdayPenalty, 0.15);
      expect(t.labels.styleMinScore, 0.1);
      expect(t.labels.languageMinConfidence, 0.7);
      expect(t.labels.moodMinScore, 0.7);
      expect(t.labels.instrumentTopRank, 3);
      expect(t.labels.instrumentMinScore, 0.3);
      expect(t.mixes.guessMinSongs, 5);
      expect(t.home.recentlyPlayedCount, 10);
      expect(t.home.favouritesCount, 20);
      expect(t.home.mostPlayedCount, 10);
      expect(t.home.moreLikeCount, 8);
      expect(t.home.mixStripSongCount, 8);
      expect(t.home.row1SearchDepth, 30);
      expect(t.home.mixStripMaxSongSeconds, 600);
      expect(t.songTags.styleSureFrom, 0.40);
      expect(t.songTags.styleMaybeFrom, 0.20);
      expect(t.songTags.tempoMediumFromBpm, 90);
      expect(t.songTags.tempoFastFromBpm, 130);
      expect(t.songTags.energyCalmBelow, 0.0);
      expect(t.songTags.energyEnergeticAbove, 0.25);
      expect(t.songTags.matchVeryCloseFrom, 0.85);
      expect(t.songTags.matchCloseFrom, 0.70);
      expect(t.queue.pageSize, 30);
      expect(t.queue.similarityShuffleTopCount, 3);
      expect(t.queue.similarityShuffleFitInPercent, 30);
      expect(t.analysis.saveBatchSongCount, 20);
      expect(t.libraryChords.longestSongMinutes, 60);
      expect(t.libraryChords.fastWorkPerMusic, 0.053);
      expect(t.libraryChords.detailedWorkPerMusic, 0.86);
      expect(t.libraryChords.saveBatchFastSongCount, 5);
      expect(t.plays.countMinSeconds, 30);
      expect(t.plays.countMinPercent, 50);
      expect(t.stats.listeningWeekCount, 4);
      expect(t.stats.mostPlayedSongCount, 5);
      expect(t.stats.topArtistCount, 4);
      expect(t.moreLikeThis.sheetSongCount, 5);
      expect(t.moreLikeThis.emptyQueueSongCount, 20);
      expect(t.moreLikeThis.mapSongCount, 40);
      expect(t.playback.pauseFadeMs, 300);
      expect(t.tagFixes.rareLanguageSongLimit, 30);
      expect(t.trimSong.closestViewSeconds, 5);
      expect(t.trimSong.previewLastSeconds, 3);
      expect(t.trimSong.smallStepMs, 100);
      expect(t.trimSong.bigStepMs, 1000);
      expect(t.trimSong.decodersPerCore, 3);
      expect(t.trimSong.maxDecoders, 12);
    });

    test('the play rule: 30 s, or half of a shorter song', () {
      const rule = PlayTuning();
      expect(rule.counts(playedMs: 29999, durationMs: 200000), isFalse);
      expect(rule.counts(playedMs: 30000, durationMs: 200000), isTrue);
      expect(rule.counts(playedMs: 19999, durationMs: 40000), isFalse);
      expect(rule.counts(playedMs: 20000, durationMs: 40000), isTrue);
    });

    test('the play rule for a song whose length is not known: 30 s', () {
      const rule = PlayTuning();
      expect(rule.counts(playedMs: 0, durationMs: 0), isFalse);
      expect(rule.counts(playedMs: 29999, durationMs: 0), isFalse);
      expect(rule.counts(playedMs: 30000, durationMs: 0), isTrue);
    });

    test('the file matches the built-in defaults', () {
      final t = Tuning.parse(text).tuning;
      const d = Tuning();
      expect(t.home.recentlyPlayedCount, d.home.recentlyPlayedCount);
      expect(t.home.mixStripMaxSongSeconds, d.home.mixStripMaxSongSeconds);
      expect(t.songTags.energyEnergeticAbove, d.songTags.energyEnergeticAbove);
      expect(t.songTags.matchCloseFrom, d.songTags.matchCloseFrom);
      expect(t.queue.pageSize, d.queue.pageSize);
      expect(t.queue.similarityShuffleTopCount, d.queue.similarityShuffleTopCount);
      expect(t.queue.similarityShuffleFitInPercent, d.queue.similarityShuffleFitInPercent);
      expect(t.mixes.guessMinSongs, d.mixes.guessMinSongs);
      expect(t.labels.moodMinScore, d.labels.moodMinScore);
      expect(t.labels.instrumentTopRank, d.labels.instrumentTopRank);
      expect(t.labels.instrumentMinScore, d.labels.instrumentMinScore);
      expect(t.moreLikeThis.sheetSongCount, d.moreLikeThis.sheetSongCount);
      expect(t.moreLikeThis.emptyQueueSongCount, d.moreLikeThis.emptyQueueSongCount);
      expect(t.moreLikeThis.mapSongCount, d.moreLikeThis.mapSongCount);
      expect(t.playback.pauseFadeMs, d.playback.pauseFadeMs);
      expect(t.tagFixes.rareLanguageSongLimit, d.tagFixes.rareLanguageSongLimit);
      expect(t.trimSong.closestViewSeconds, d.trimSong.closestViewSeconds);
      expect(t.trimSong.previewLastSeconds, d.trimSong.previewLastSeconds);
      expect(t.trimSong.smallStepMs, d.trimSong.smallStepMs);
      expect(t.trimSong.bigStepMs, d.trimSong.bigStepMs);
      expect(t.trimSong.decodersPerCore, d.trimSong.decodersPerCore);
      expect(t.trimSong.maxDecoders, d.trimSong.maxDecoders);
    });

    test('the effects\' own settings match the built-in defaults', () {
      final read = Tuning.parse(text).tuning.effects.settings;
      for (final setting in EffectSetting.values) {
        final t = read[setting]!, d = EffectsTuning.defaultSettings[setting]!;
        expect(
          [t.min, t.max, t.step, t.standard, t.byRoom],
          [d.min, d.max, d.step, d.standard, d.byRoom],
          reason: setting.name,
        );
        for (final room in ReverbRoom.values) {
          expect(
            t.snapped(t.standardIn(room)),
            t.standardIn(room),
            reason: '${setting.name} is on a step',
          );
        }
      }
    });

    test('a setting outside the engine\'s range falls back alone and is reported', () {
      final json = jsonDecode(text) as Map<String, Object?>;
      final effects = json['effects']! as Map<String, Object?>;
      final settings = effects['settings']! as Map<String, Object?>;
      settings['reverbDecay'] = {
        'min': 0.2,
        'max': 99,
        'step': 0.1,
        'standard': {'smallRoom': 0.3, 'stage': 1.2, 'hall': 3.1},
      };
      final parsed = Tuning.parse(jsonEncode(json));
      expect(parsed.tuning.effects.settingOf(EffectSetting.reverbDecay).max, 8);
      expect(
        parsed.tuning.effects.settingOf(EffectSetting.reverbDecay).standardIn(ReverbRoom.hall),
        3.1,
      );
      expect(parsed.problems.single, contains('reverbDecay.max'));
    });

    test('the search block matches the spec and the built-in defaults', () {
      final t = Tuning.parse(text).tuning.search;
      const d = SearchTuning();
      expect(t.typoMaxEdits, 1);
      expect(t.typoMinWordLength, 4);
      expect(t.scoreFieldStart, 4);
      expect(t.scoreWordStart, 3);
      expect(t.scoreInsideWord, 2);
      expect(t.scoreTypoWord, 1);
      expect(t.scoreTypoWordStart, 0.8);
      expect(t.titleBonus, 0.5);
      expect(t.lyricsDelayMs, 600);
      expect([t.songsShown, t.artistsShown, t.albumsShown, t.playlistsShown], [4, 3, 3, 3]);
      expect(t.lyricsShown, 3);
      expect(t.typoMinPrefixLength, d.typoMinPrefixLength);
      expect(t.folderWeight, d.folderWeight);
      expect(t.labelsShown, d.labelsShown);
      expect(t.maxLyricResults, d.maxLyricResults);
    });

    test('the playlist import block matches the built-in default', () {
      final t = Tuning.parse(text).tuning.playlistImport;
      expect(t.durationToleranceSeconds, 2);
      expect(t.durationToleranceSeconds, const PlaylistImportTuning().durationToleranceSeconds);
      expect(
        Tuning.parse('{"version": 1, "playlistImport": {"durationToleranceSeconds": -1}}').problems,
        contains(startsWith('playlistImport.durationToleranceSeconds = -1 is not valid')),
      );
    });

    test('the backup block matches the built-in default', () {
      final t = Tuning.parse(text).tuning.backup;
      const d = BackupTuning();
      expect(t.keepCount, 10);
      expect(t.keepCount, d.keepCount);
      expect(t.restoreDurationToleranceSeconds, d.restoreDurationToleranceSeconds);
      expect(t.maxBackupMegabytes, d.maxBackupMegabytes);
      expect(t.maxAnalysisMegabytes, d.maxAnalysisMegabytes);
      expect(t.maxChordsMegabytes, d.maxChordsMegabytes);
      expect(t.maxFullBackupFiles, d.maxFullBackupFiles);
      expect(t.maxFullBackupListMegabytes, d.maxFullBackupListMegabytes);
      expect(t.maxFullBackupListBytes, 67108864);
      expect(t.maxFullBackupNameBytes, d.maxFullBackupNameBytes);
      expect(t.maxFullBackupNameParts, d.maxFullBackupNameParts);
      expect(t.maxFullBackupMusicListMegabytes, d.maxFullBackupMusicListMegabytes);
      expect(t.maxFullBackupMusicListBytes, 67108864);
      expect(
        Tuning.parse('{"version": 1, "backup": {"keepCount": 0}}').problems,
        contains(startsWith('backup.keepCount = 0 is not valid')),
      );
    });

    test('every key in the README table exists in the file', () {
      // Only the tuning.json section: other files in assets/config/ have their own tables.
      final readme = File('assets/config/README.md')
          .readAsStringSync()
          .split(RegExp(r'^## ', multiLine: true))
          .firstWhere((section) => section.startsWith('tuning.json'));
      final keys = RegExp(
        r'^\| `([a-zA-Z.]+)` \|',
        multiLine: true,
      ).allMatches(readme).map((m) => m.group(1)!);
      for (final key in keys) {
        expect(text, contains('"${key.split('.').last}"'), reason: key);
      }
    });
  });

  group('safe fallback', () {
    test('not JSON gives all defaults', () {
      final result = Tuning.parse('{oops');
      expect(result.problems.single, startsWith('not valid JSON'));
      expect(result.tuning.mixes.mixCount, 8);
    });

    test('a bad value falls back alone and is reported', () {
      final result = Tuning.parse(
        '{"version": 1, '
        '"moreLikeThis": {"seedWeight": 7, "lastSongWeight": 0.3}, '
        '"mixes": {"mixCount": "eight"}, "labels": {}}',
      );
      expect(result.tuning.moreLikeThis.seedWeight, 0.5);
      expect(result.tuning.moreLikeThis.lastSongWeight, 0.3);
      expect(result.tuning.mixes.mixCount, 8);
      expect(result.problems, contains(startsWith('moreLikeThis.seedWeight = 7 is not valid')));
      expect(result.problems, contains(startsWith('mixes.mixCount = eight')));
    });

    test('a missing new section falls back to its defaults and is reported', () {
      final result = Tuning.parse('{"version": 1, "queue": {"pageSize": 0}}');
      expect(result.tuning.home.row1SearchDepth, 30);
      expect(result.tuning.songTags.styleSureFrom, 0.40);
      expect(result.tuning.queue.pageSize, 30);
      expect(result.problems, contains('home is missing or not an object'));
      expect(result.problems, contains(startsWith('queue.pageSize = 0 is not valid')));
    });

    test('an out-of-range instrument rank falls back to 3', () {
      final result = Tuning.parse(
        '{"version": 1, "labels": {"instrumentTopRank": 41, "moodMinScore": 0.8}}',
      );
      expect(result.tuning.labels.instrumentTopRank, 3);
      expect(result.tuning.labels.moodMinScore, 0.8);
      expect(result.problems, contains(startsWith('labels.instrumentTopRank = 41 is not valid')));
    });

    test('a bad search value falls back alone and is reported', () {
      final result = Tuning.parse(
        '{"version": 1, "search": {"typoMaxEdits": 5, "lyricsDelayMs": 250}}',
      );
      expect(result.tuning.search.typoMaxEdits, 1);
      expect(result.tuning.search.lyricsDelayMs, 250);
      expect(result.problems, contains(startsWith('search.typoMaxEdits = 5 is not valid')));
    });

    // ---- Android Auto (milestone 6) ----
    test('the car block matches the built-in defaults', () {
      final t = Tuning.parse(File(Tuning.assetPath).readAsStringSync()).tuning.car;
      const d = CarTuning();
      expect(t.snapshotDelayMs, d.snapshotDelayMs);
      expect(t.recentSongCount, d.recentSongCount);
    });

    test('a bad car value falls back alone and is reported', () {
      final result = Tuning.parse(
        '{"version": 1, "car": {"recentSongCount": 0, "snapshotDelayMs": 500}}',
      );
      expect(result.tuning.car.recentSongCount, 50);
      expect(result.tuning.car.snapshotDelayMs, 500);
      expect(result.problems, contains(startsWith('car.recentSongCount = 0 is not valid')));
    });

    test('the library block matches the built-in default, and a bad value falls back', () {
      final t = Tuning.parse(File(Tuning.assetPath).readAsStringSync()).tuning.library;
      const d = LibraryTuning();
      expect(t.rescanOnResumeMinGapSeconds, d.rescanOnResumeMinGapSeconds);
      final bad = Tuning.parse('{"version": 1, "library": {"rescanOnResumeMinGapSeconds": -1}}');
      expect(bad.tuning.library.rescanOnResumeMinGapSeconds, 30);
      expect(
        bad.problems,
        contains(startsWith('library.rescanOnResumeMinGapSeconds = -1 is not valid')),
      );
    });

    test('the smartLength block matches the built-in default, and a bad value falls back', () {
      final t = Tuning.parse(File(Tuning.assetPath).readAsStringSync()).tuning.smartLength;
      const d = SmartLengthTuning();
      expect(
        [t.fineStepSeconds, t.fineUpToSeconds, t.coarseStepSeconds, t.upToSeconds],
        [d.fineStepSeconds, d.fineUpToSeconds, d.coarseStepSeconds, d.upToSeconds],
      );
      final bad = Tuning.parse('{"version": 1, "smartLength": {"fineStepSeconds": 0}}');
      expect(bad.tuning.smartLength.fineStepSeconds, 15);
      expect(bad.problems, contains(startsWith('smartLength.fineStepSeconds = 0 is not valid')));
    });

    test('an unknown version uses defaults', () {
      final result = Tuning.parse('{"version": 2, "labels": {"styleMinScore": 0.5}}');
      expect(result.tuning.labels.styleMinScore, 0.1);
      expect(result.problems.single, contains('version 2'));
    });

    test('a missing asset gives defaults instead of crashing', () async {
      final tuning = await loadTuning(_EmptyBundle());
      expect(tuning.labels.styleTopGuesses, 3);
    });
  });
}

class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw FlutterError('Unable to load asset: $key');
}
