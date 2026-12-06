import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/features/now_playing/song_tags.dart';
import 'package:music_player/features/now_playing/song_tags_wording.dart';

/// A made-up analysis row. Every mood and the danceability default to 0, so each test sets only
/// the numbers it is about.
SongAnalysisRow analysis({
  List<(String, double)> styles = const [('Pop---K-pop', 0.5)],
  bool hasVocals = true,
  String? languageCode = 'ko',
  double? languageProbability = 0.9,
  double? bpm = 120,
  String? musicalKey = 'C major',
  double danceability = 0,
  double happy = 0,
  double sad = 0,
  double relaxed = 0,
  double aggressive = 0,
  AnalysisSource source = AnalysisSource.imported,
}) {
  (String, double)? style(int i) => i < styles.length ? styles[i] : null;
  return SongAnalysisRow(
    songId: 1,
    source: source,
    style1: style(0)?.$1,
    style1Score: style(0)?.$2,
    style2: style(1)?.$1,
    style2Score: style(1)?.$2,
    style3: style(2)?.$1,
    style3Score: style(2)?.$2,
    hasVocals: hasVocals,
    voiceProbability: hasVocals ? 0.9 : 0.1,
    languageCode: languageCode,
    languageProbability: languageProbability,
    bpm: bpm,
    musicalKey: musicalKey,
    danceability: danceability,
    moodHappy: happy,
    moodSad: sad,
    moodRelaxed: relaxed,
    moodAggressive: aggressive,
    embedding: Uint8List(0),
    analysedAt: DateTime(2026, 1, 1),
    languageVersion: 0,
    tempoKeyVersion: 0,
    loudnessVersion: 0,
  );
}

LabelFix fix(LabelField field, LabelFixAction action, String? value) => LabelFix(
  id: 1,
  songId: 1,
  field: field,
  action: action,
  value: value,
  createdAt: DateTime(2026, 2, 1),
);

SongTags tagsOf(
  SongAnalysisRow row, {
  List<LabelFix> fixes = const [],
  SongTagTuning words = const SongTagTuning(),
}) => songTags(row, fixes, const LabelTuning(), words);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  test('the default cut-offs are the ones the spec names', () {
    // The boundary tests below use the defaults; pin them so a changed default is noticed.
    const words = SongTagTuning();
    expect(words.styleSureFrom, 0.40);
    expect(words.styleMaybeFrom, 0.20);
    expect(words.tempoMediumFromBpm, 90);
    expect(words.tempoFastFromBpm, 130);
    expect(words.moodVeryFrom, 0.90);
    expect(words.moodPlainFrom, 0.70);
    expect(words.energyCalmBelow, 0.0);
    expect(words.energyEnergeticAbove, 0.25);
  });

  group('style confidence', () {
    StyleConfidence at(double score) =>
        tagsOf(analysis(styles: [('Pop---K-pop', score)])).styleConfidence;

    test('sure from 0.40, maybe just below', () {
      expect(at(0.40), StyleConfidence.sure);
      expect(at(0.39), StyleConfidence.maybe);
    });

    test('maybe from 0.20, unsure just below', () {
      expect(at(0.20), StyleConfidence.maybe);
      // 0.19 is still above the 0.1 label minimum, so it is the cut-off that makes it unsure.
      expect(at(0.19), StyleConfidence.unsure);
    });

    test('no style guesses at all is unsure', () {
      expect(tagsOf(analysis(styles: const [])).styleConfidence, StyleConfidence.unsure);
    });
  });

  group('tempo', () {
    Tempo? at(double bpm) => tagsOf(analysis(bpm: bpm)).tempo;

    test('slow below 90 BPM, medium from 90', () {
      expect(at(89), Tempo.slow);
      expect(at(90), Tempo.medium);
    });

    test('medium below 130 BPM, fast from 130', () {
      expect(at(129), Tempo.medium);
      expect(at(130), Tempo.fast);
    });

    test('no BPM means no tempo and no tempo line', () {
      final tags = tagsOf(analysis(bpm: null));
      expect(tags.tempo, isNull);
      expect(tags.tempoValue(l10n), isNull);
    });
  });

  group('mood level', () {
    MoodLevel at(double happy) => tagsOf(analysis(happy: happy, relaxed: 0.1)).moodLevel;

    test('Very from 0.90, plain just below', () {
      expect(at(0.90), MoodLevel.very);
      expect(at(0.89), MoodLevel.plain);
    });

    test('plain from 0.70, A bit just below', () {
      expect(at(0.70), MoodLevel.plain);
      expect(at(0.69), MoodLevel.aBit);
    });
  });

  group('energy', () {
    test('is (danceability + happy + aggressive)/3 − relaxed/3', () {
      final tags = tagsOf(analysis(danceability: 0.9, happy: 0.6, aggressive: 0.3, relaxed: 0.3));
      expect(tags.energy, closeTo(0.5, 1e-9));
    });

    EnergyWord at({double danceability = 0, double relaxed = 0}) =>
        tagsOf(analysis(danceability: danceability, relaxed: relaxed)).energyWord;

    test('Calm below 0, Steady at 0', () {
      expect(at(relaxed: 0.03), EnergyWord.calm); // energy −0.01
      expect(at(), EnergyWord.steady); // energy 0
    });

    test('Steady at 0.25, Energetic above', () {
      expect(at(danceability: 0.75), EnergyWord.steady); // energy 0.25
      expect(at(danceability: 0.78), EnergyWord.energetic); // energy 0.26
    });

    test('the scale spreads the whole range −1/3 to 1, so calm songs differ', () {
      expect(tagsOf(analysis(relaxed: 1)).energyPosition, closeTo(0, 1e-9));
      expect(tagsOf(analysis()).energyPosition, closeTo(0.25, 1e-9));
      expect(tagsOf(analysis(relaxed: 0.5)).energyPosition, closeTo(0.125, 1e-9));
      expect(
        tagsOf(analysis(danceability: 1, happy: 1, aggressive: 1)).energyPosition,
        closeTo(1, 1e-9),
      );
    });

    test('words Calm, Steady and Energetic', () {
      expect(tagsOf(analysis(relaxed: 0.9)).energyValue(l10n), 'Calm');
      expect(tagsOf(analysis()).energyValue(l10n), 'Steady');
      expect(tagsOf(analysis(danceability: 0.9, happy: 0.9)).energyValue(l10n), 'Energetic');
    });
  });

  test('every cut-off comes from SongTagTuning, not from the code', () {
    const words = SongTagTuning(
      styleSureFrom: 0.8,
      styleMaybeFrom: 0.6,
      tempoMediumFromBpm: 100,
      tempoFastFromBpm: 160,
      moodVeryFrom: 0.95,
      moodPlainFrom: 0.85,
      energyCalmBelow: 0.2,
      energyEnergeticAbove: 0.5,
    );
    // Each value is on the "higher" side of the default cut-off and the "lower" side of the
    // tuned one, so the defaults would give a different answer every time.
    final tags = tagsOf(
      analysis(styles: [('Pop---K-pop', 0.7)], bpm: 140, happy: 0.9, danceability: 0.3),
      words: words,
    );
    expect(tags.styleConfidence, StyleConfidence.maybe); // default: sure
    expect(tags.tempo, Tempo.medium); // default: fast
    expect(tags.moodLevel, MoodLevel.plain); // default: very
    expect(tags.energy, closeTo(0.4, 1e-9));
    expect(tags.energyWord, EnergyWord.steady); // default: energetic

    final low = tagsOf(analysis(styles: [('Pop---K-pop', 0.5)], bpm: 95), words: words);
    expect(low.styleConfidence, StyleConfidence.unsure); // default: sure
    expect(low.tempo, Tempo.slow); // default: medium
    expect(tagsOf(analysis(danceability: 0.45), words: words).energyWord, EnergyWord.calm);
  });

  group('fixes', () {
    test('a style fix makes the style "fixed by you" and shows the fixed style', () {
      final tags = tagsOf(
        analysis(styles: [('Pop---K-pop', 0.15)]),
        fixes: [fix(LabelField.style, LabelFixAction.set, 'Rock---Punk')],
      );
      expect(tags.styleConfidence, StyleConfidence.fixedByYou);
      expect(tags.styleNames, containsAll(['K-pop', 'Punk']));
      expect(tags.styleHint(l10n), isNull);
      expect(tags.chipConfidence.name, 'fixedByYou');
    });

    test('marking a sung song Instrumental drops its language', () {
      final tags = tagsOf(
        analysis(languageCode: 'ko', languageProbability: 0.95),
        fixes: [fix(LabelField.vocals, LabelFixAction.set, VocalsValue.instrumental)],
      );
      expect(tags.hasVocals, isFalse);
      expect(tags.isVocalsFixed, isTrue);
      expect(tags.language, isA<LanguageNoSinging>());
      expect(tags.languageValue(l10n), 'No singing');
      expect(tags.voiceValue(l10n), 'Instrumental');
    });

    test('a set language is shown and marked fixed', () {
      final tags = tagsOf(
        analysis(languageCode: 'ko', languageProbability: 0.3),
        fixes: [fix(LabelField.language, LabelFixAction.set, 'ja')],
      );
      expect(tags.languageValue(l10n), 'Japanese');
      expect(tags.isLanguageFixed, isTrue);
    });

    test('a rejected language guess is not offered as "Maybe …"', () {
      final tags = tagsOf(
        analysis(languageCode: 'km', languageProbability: 0.3),
        fixes: [fix(LabelField.language, LabelFixAction.remove, 'km')],
      );
      // Design: "Unknown" with "You said: not Khmer" instead.
      expect(tags.language, isA<LanguageRemovedByYou>());
      expect(tags.languageHint(l10n), 'You said: not Khmer');
    });
  });

  test('an unsure language shows "Language: unsure" with the guess as a hint', () {
    final tags = tagsOf(analysis(languageCode: 'km', languageProbability: 0.3));
    expect(tags.languageValue(l10n), 'Unsure');
    expect(tags.languageHint(l10n), 'Maybe Khmer, too unsure to show');
    expect(tags.isLanguageFixed, isFalse);
  });

  test('songs tagged on the phone show language, tempo and key like imported ones', () {
    final tags = tagsOf(
      analysis(
        source: AnalysisSource.phone,
        languageCode: 'ja',
        languageProbability: 0.93,
        bpm: 128.4,
        musicalKey: 'Eb major',
      ),
    );
    expect(tags.language, isA<LanguageShown>());
    expect((tags.language as LanguageShown).code, 'ja');
    expect(tags.bpm, 128);
    expect(tags.tempo, Tempo.medium);
    expect(tags.musicalKey, 'Eb major');
  });

  test('a confident language shows its name with no hint', () {
    final tags = tagsOf(analysis(languageCode: 'ko', languageProbability: 0.9));
    expect(tags.languageValue(l10n), 'Korean');
    expect(tags.languageHint(l10n), isNull);
  });

  group('wording', () {
    test('style: "Sounds like: Pop · K-pop", "Maybe …", "Style: unsure"', () {
      final sure = tagsOf(analysis(styles: [('Pop---Pop', 0.6), ('Pop---K-pop', 0.3)]));
      expect(sure.styleValue(l10n), 'Sounds like: Pop · K-pop');
      expect(sure.styleHint(l10n), 'Fairly sure');
      final maybe = tagsOf(analysis(styles: [('Pop---Pop', 0.3), ('Pop---K-pop', 0.2)]));
      expect(maybe.styleValue(l10n), 'Maybe Pop · K-pop');
      expect(maybe.styleHint(l10n), 'Not sure, a rough guess');
      final unsure = tagsOf(analysis(styles: [('Pop---Pop', 0.15)]));
      expect(unsure.styleValue(l10n), 'Unsure');
      expect(unsure.styleHint(l10n), 'Too unsure to name');
    });

    test('only the first two styles are named, best first', () {
      final tags = tagsOf(
        analysis(styles: [('Pop---K-pop', 0.6), ('Pop---Pop', 0.3), ('Rock---Punk', 0.2)]),
      );
      expect(tags.styleNames, ['K-pop', 'Pop']);
    });

    test('tempo: "123 BPM (medium)"', () {
      expect(tagsOf(analysis(bpm: 123.4)).tempoValue(l10n), '123 BPM (medium)');
      expect(tagsOf(analysis(bpm: 80)).tempoValue(l10n), '80 BPM (slow)');
      expect(tagsOf(analysis(bpm: 140)).tempoValue(l10n), '140 BPM (fast)');
    });

    test('mood: "Relaxed, also happy", "Very …", "A bit …"', () {
      expect(tagsOf(analysis(relaxed: 0.75, happy: 0.5)).moodValue(l10n), 'Relaxed, also happy');
      expect(tagsOf(analysis(sad: 0.95, relaxed: 0.4)).moodValue(l10n), 'Very sad, also relaxed');
      expect(
        tagsOf(analysis(aggressive: 0.5, happy: 0.3)).moodValue(l10n),
        'A bit aggressive, also happy',
      );
    });
  });

  test('Sound and Instruments come from the scores and the song\'s fixes', () {
    final row = analysis().copyWith(
      soundParty: const Value(0.82),
      soundAcoustic: const Value(0.1),
      soundElectronic: const Value(0.69),
      instrumentScoresJson: const Value('{"synthesizer": 0.9, "drums": 0.5}'),
    );
    final tags = songTags(
      row,
      const [],
      const LabelTuning(),
      const SongTagTuning(),
      familyFixes: familyFixesFor(1, TagFamily.instrument, ['piano']),
    );
    expect(tags.sounds!.tags, ['party']);
    expect(tags.sounds!.isFixed, isFalse);
    expect(tags.instruments!.aiTags, ['synth', 'drums']);
    expect(tags.instruments!.tags, ['piano']);
    expect(tags.instruments!.isFixed, isTrue);
  });

  group('Song info after the user\'s tempo, key and mood fixes (design 2026-12-06c)', () {
    test('a tempo, key and mood fix show instead of the AI\'s guess', () {
      final tags = tagsOf(
        analysis(bpm: 140, musicalKey: 'C major', happy: 0.9, aggressive: 0.3),
        fixes: [
          fix(LabelField.bpm, LabelFixAction.set, '80'),
          fix(LabelField.key, LabelFixAction.set, 'D minor'),
          fix(LabelField.mood, LabelFixAction.set, 'sad'),
        ],
      );
      expect(tags.tempoValue(l10n), '80 BPM (slow)');
      expect(tags.keyValue(l10n), 'D minor');
      expect(tags.moodValue(l10n), 'Sad');
      for (final field in [LabelField.bpm, LabelField.key, LabelField.mood]) {
        expect(tags.isFixed(field), isTrue, reason: '$field');
      }
      expect(tags.aiSaid(l10n, LabelField.bpm), '140 BPM');
      expect(tags.aiSaid(l10n, LabelField.key), 'C major');
      expect(tags.aiSaid(l10n, LabelField.mood), 'Very happy, also aggressive');
    });

    test('"don\'t tag" shows "Not tagged" for voice, tempo, key and mood', () {
      final tags = tagsOf(
        analysis(),
        fixes: [
          fix(LabelField.vocals, LabelFixAction.clear, null),
          fix(LabelField.bpm, LabelFixAction.clear, null),
          fix(LabelField.key, LabelFixAction.clear, null),
          fix(LabelField.mood, LabelFixAction.clear, null),
        ],
      );
      expect(tags.voiceValue(l10n), 'Not tagged');
      expect(tags.tempoValue(l10n), 'Not tagged');
      expect(tags.keyValue(l10n), 'Not tagged');
      expect(tags.moodValue(l10n), 'Not tagged');
    });

    test('no fix: the AI\'s values and no "Fixed by you"', () {
      final tags = tagsOf(analysis(bpm: null, musicalKey: null));
      expect(tags.tempoValue(l10n), isNull);
      expect(tags.keyValue(l10n), isNull);
      for (final field in LabelField.values) {
        expect(tags.isFixed(field), isFalse, reason: '$field');
      }
    });

    test('style and language "don\'t tag" say "No style" and "No language"', () {
      final tags = tagsOf(
        analysis(),
        fixes: [
          fix(LabelField.style, LabelFixAction.clear, null),
          fix(LabelField.language, LabelFixAction.clear, null),
        ],
      );
      expect(tags.styleValue(l10n), 'No style');
      expect(tags.languageValue(l10n), 'No language');
      expect(tags.isFixed(LabelField.language), isTrue);
      expect(tags.aiSaid(l10n, LabelField.style), 'K-pop');
      expect(tags.aiSaid(l10n, LabelField.language), 'Korean');
    });
  });

  group('Song info explains a missing language', () {
    test('Instrumental took the language away', () {
      final tags = tagsOf(
        analysis(),
        fixes: [fix(LabelField.vocals, LabelFixAction.set, VocalsValue.instrumental)],
      );
      expect(tags.languageValue(l10n), 'No singing');
      expect(tags.languageHint(l10n), 'Removed when you marked it Instrumental');
      // A linked change is not a language fix.
      expect(tags.isFixed(LabelField.language), isFalse);
    });

    test('a language hidden from Styles says "Not shown"', () {
      final tags = songTags(
        analysis(),
        const [],
        const LabelTuning(),
        const SongTagTuning(),
        hiddenLanguages: const {'ko'},
      );
      expect(tags.languageValue(l10n), 'Not shown');
      expect(
        tags.languageHint(l10n),
        'You hid Korean. Show it again in Library › Styles.',
      );
    });

    test('"Not Korean" says "You said: not Korean"', () {
      final tags = tagsOf(
        analysis(),
        fixes: [fix(LabelField.language, LabelFixAction.remove, 'ko')],
      );
      expect(tags.languageValue(l10n), 'Unknown');
      expect(tags.languageHint(l10n), 'You said: not Korean');
    });
  });
}
