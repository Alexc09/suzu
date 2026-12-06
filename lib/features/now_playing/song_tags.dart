import 'dart:math';

import '../../data/config/tuning.dart';
import '../../data/database/app_database.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/song_facts.dart' show songEnergy, songEnergyScalePosition;
import '../../data/queries/analysis_queries.dart' show soundInstrumentScoresOf;

/// How a song's AI tags are worded, with the honesty rules of spec §6.2–6.5 and the user's fixes
/// applied (spec §0). Pure, so it is tested without the UI.

// The cut-offs for every word below come from `songTags` in tuning.json (SongTagTuning).

enum StyleConfidence { sure, maybe, unsure, fixedByYou }

enum Tempo { slow, medium, fast }

enum Mood { happy, sad, relaxed, aggressive }

enum MoodLevel { aBit, plain, very }

enum EnergyWord { calm, steady, energetic }

/// The language line: a confident language, an unsure guess, or no singing.
sealed class LanguageTag {
  const LanguageTag();
}

class LanguageShown extends LanguageTag {
  const LanguageShown(this.code, {required this.isFixed});
  final String code;
  final bool isFixed;
}

class LanguageUnsure extends LanguageTag {
  const LanguageUnsure(this.guessCode);

  /// The model's weak guess, shown only as a hint; null when there is none.
  final String? guessCode;
}

class LanguageNoSinging extends LanguageTag {
  const LanguageNoSinging({this.removedWithInstrumental = false});

  /// The AI showed a language, and the user's "Instrumental" fix took it away
  /// ("Removed when you marked it Instrumental").
  final bool removedWithInstrumental;
}

/// The user picked "None of these / don't tag" in "Wrong language?".
class LanguageClearedByYou extends LanguageTag {
  const LanguageClearedByYou();
}

/// The song's language is hidden library-wide ("You hid Japanese").
class LanguageHiddenByYou extends LanguageTag {
  const LanguageHiddenByYou(this.code);
  final String code;
}

/// The user said the song is not in [code] ("You said: not Japanese").
class LanguageRemovedByYou extends LanguageTag {
  const LanguageRemovedByYou(this.code);
  final String code;
}

class SongTags {
  const SongTags({
    required this.styleConfidence,
    required this.styleNames,
    required this.hasVocals,
    required this.isVocalsFixed,
    this.isVocalsCleared = false,
    required this.language,
    required this.bpm,
    required this.tempo,
    required this.musicalKey,
    required this.mood,
    required this.moodLevel,
    required this.secondMood,
    required this.energy,
    required this.energyWord,
    this.sounds,
    this.instruments,
    this.isTempoFixed = false,
    this.isKeyFixed = false,
    this.isMoodFixed = false,
    this.fixedMood,
    this.ai = const SongAiGuess(),
  });

  final StyleConfidence styleConfidence;

  /// Short style names after fixes, best guess first ("Pop", "K-pop"); empty when unsure.
  final List<String> styleNames;
  final bool hasVocals;
  final bool isVocalsFixed;

  /// The user picked "don't tag" in "Singing or instrumental?" ("Not tagged").
  final bool isVocalsCleared;
  final LanguageTag language;
  final int? bpm;
  final Tempo? tempo;
  final String? musicalKey;
  final Mood mood;
  final MoodLevel moodLevel;

  /// The second-strongest mood ("Relaxed, also happy").
  final Mood secondMood;

  /// (danceability + happy + aggressive)/3 − relaxed/3 (spec §0 "Energy").
  final double energy;

  /// Where the dot sits on the Calm–Energetic scale, 0–1.
  double get energyPosition => songEnergyScalePosition(energy);

  /// Calm below `energyCalmBelow`, Energetic above `energyEnergeticAbove`, Steady in between
  /// (spec §0 "Energy").
  final EnergyWord energyWord;

  /// Sound tags (Party, Acoustic, Electronic) after the rules and fixes;
  /// null when not computed.
  final SongFamilyTagView? sounds;

  /// Instrument tags (Piano, Synth …) after the rules and fixes.
  final SongFamilyTagView? instruments;

  /// The user set or cleared the tempo; [bpm] and [tempo] then hold the fix
  /// (null for "don't tag").
  final bool isTempoFixed;

  /// The user set or cleared the key; [musicalKey] then holds the fix.
  final bool isKeyFixed;

  /// The user set or cleared the mood: [fixedMood] is the pick, null for
  /// "don't tag". [mood], [moodLevel] and [secondMood] stay the AI's.
  final bool isMoodFixed;
  final Mood? fixedMood;

  /// The AI's own guesses, for "AI said: …" on a fixed row.
  final SongAiGuess ai;
}

/// What the AI guessed before any fix, for "AI said: …" in Song info.
class SongAiGuess {
  const SongAiGuess({
    this.styleName,
    this.hasVocals = true,
    this.languageCode,
    this.bpm,
    this.musicalKey,
  });

  /// The top style's short name ("K-pop"); null when there is none.
  final String? styleName;
  final bool hasVocals;

  /// The AI's language guess, shown or not; null when there is none.
  final String? languageCode;
  final int? bpm;
  final String? musicalKey;
}

/// How many style names the chip and Song info show.
const int shownStyleCount = 2;

/// The tags of [analysis] with [fixes] and [familyFixes] (this song's,
/// oldest first) applied. [hiddenLanguages] are the language codes the user
/// hid library-wide ("Hide this label").
SongTags songTags(
  SongAnalysisRow analysis,
  List<LabelFix> fixes,
  LabelTuning tuning,
  SongTagTuning words, {
  List<TagFamilyFix> familyFixes = const [],
  Set<String> hiddenLanguages = const {},
}) {
  final guesses = [
    (analysis.style1, analysis.style1Score),
    (analysis.style2, analysis.style2Score),
    (analysis.style3, analysis.style3Score),
  ];
  final present = [
    for (final (label, score) in guesses)
      if (label != null && score != null) (label, score),
  ];
  final userFixes = [
    for (final fix in fixes)
      UserLabelFix(songId: fix.songId, field: fix.field, action: fix.action, value: fix.value),
  ];
  final scores = soundInstrumentScoresOf(analysis);
  final labels = computeLibraryLabels([_guessesOf(analysis, present, scores)], userFixes, tuning);
  final styles = labels.stylesBySongId[analysis.songId] ?? const <String>{};
  final orderedStyles = [
    for (final (label, _) in present)
      if (styles.contains(label)) label,
    for (final label in styles)
      if (!present.any((g) => g.$1 == label)) label,
  ];
  final isStyleFixed = fixes.any((f) => f.field == LabelField.style);
  final topScore = present.isEmpty ? 0.0 : present.first.$2;
  final confidence = isStyleFixed
      ? StyleConfidence.fixedByYou
      : orderedStyles.isEmpty || topScore < words.styleMaybeFrom
      ? StyleConfidence.unsure
      : topScore < words.styleSureFrom
      ? StyleConfidence.maybe
      : StyleConfidence.sure;

  final vocalsFixes = fixes.where((f) => f.field == LabelField.vocals).toList();
  final shownLanguage = labels.languageBySongId[analysis.songId];
  final isInstrumental = vocalsFixes.isEmpty
      ? !analysis.hasVocals
      : _isInstrumentalAfter(vocalsFixes.last, analysis.hasVocals);
  final languageSheetFix = _lastSheetFix(fixes, LabelField.language);
  final isLanguageFixed = fixes.any((f) => f.field == LabelField.language);
  final aiShownLanguage = computeLibraryLabels(
    [_guessesOf(analysis, present, scores)],
    const [],
    tuning,
  ).languageBySongId[analysis.songId];
  final guess = analysis.languageCode;
  final LanguageTag language;
  if (languageSheetFix?.action == LabelFixAction.clear) {
    language = const LanguageClearedByYou();
  } else if (shownLanguage != null && !isLanguageFixed && hiddenLanguages.contains(shownLanguage)) {
    language = LanguageHiddenByYou(shownLanguage);
  } else if (shownLanguage != null) {
    language = LanguageShown(shownLanguage, isFixed: isLanguageFixed);
  } else if (isInstrumental) {
    language = LanguageNoSinging(
      removedWithInstrumental: vocalsFixes.isNotEmpty && aiShownLanguage != null,
    );
  } else if (guess != null &&
      fixes.any(
        (f) =>
            f.field == LabelField.language && f.action == LabelFixAction.remove && f.value == guess,
      )) {
    language = LanguageRemovedByYou(guess);
  } else {
    language = LanguageUnsure(_unsureGuess(analysis, fixes));
  }

  final moodFix = _lastSheetFix(fixes, LabelField.mood);
  final bpmFix = _lastSheetFix(fixes, LabelField.bpm);
  final keyFix = _lastSheetFix(fixes, LabelField.key);

  final moods = {
    Mood.happy: analysis.moodHappy,
    Mood.sad: analysis.moodSad,
    Mood.relaxed: analysis.moodRelaxed,
    Mood.aggressive: analysis.moodAggressive,
  }.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
  final strongest = moods.first.value;
  final aiBpm = analysis.bpm?.round();
  final bpm = bpmFix == null
      ? aiBpm
      : bpmFix.action == LabelFixAction.set
      ? int.tryParse(bpmFix.value ?? '')
      : null;
  final energy = songEnergy(
    danceability: analysis.danceability,
    moodHappy: analysis.moodHappy,
    moodAggressive: analysis.moodAggressive,
    moodRelaxed: analysis.moodRelaxed,
  );
  return SongTags(
    styleConfidence: confidence,
    styleNames: [for (final label in orderedStyles.take(shownStyleCount)) shortStyleName(label)],
    hasVocals: !isInstrumental,
    isVocalsFixed: vocalsFixes.isNotEmpty,
    isVocalsCleared: vocalsFixes.isNotEmpty && vocalsFixes.last.action == LabelFixAction.clear,
    language: language,
    bpm: bpm,
    tempo: bpm == null
        ? null
        : bpm < words.tempoMediumFromBpm
        ? Tempo.slow
        : bpm < words.tempoFastFromBpm
        ? Tempo.medium
        : Tempo.fast,
    musicalKey: keyFix == null
        ? analysis.musicalKey
        : keyFix.action == LabelFixAction.set
        ? keyFix.value
        : null,
    isTempoFixed: bpmFix != null,
    isKeyFixed: keyFix != null,
    isMoodFixed: moodFix != null,
    fixedMood: moodFix?.action == LabelFixAction.set
        ? Mood.values.asNameMap()[moodFix!.value]
        : null,
    ai: SongAiGuess(
      styleName: present.isEmpty ? null : shortStyleName(present.first.$1),
      hasVocals: analysis.hasVocals,
      languageCode: guess,
      bpm: aiBpm,
      musicalKey: analysis.musicalKey,
    ),
    mood: moods.first.key,
    moodLevel: strongest >= words.moodVeryFrom
        ? MoodLevel.very
        : strongest >= words.moodPlainFrom
        ? MoodLevel.plain
        : MoodLevel.aBit,
    secondMood: moods[min(1, moods.length - 1)].key,
    energy: energy,
    energyWord: energy < words.energyCalmBelow
        ? EnergyWord.calm
        : energy > words.energyEnergeticAbove
        ? EnergyWord.energetic
        : EnergyWord.steady,
    sounds: songFamilyTagView(TagFamily.sound, scores, familyFixes, tuning),
    instruments: songFamilyTagView(TagFamily.instrument, scores, familyFixes, tuning),
  );
}

SongLabelGuesses _guessesOf(
  SongAnalysisRow analysis,
  List<(String, double)> present,
  SoundInstrumentScores scores,
) => SongLabelGuesses(
  songId: analysis.songId,
  styles: [for (final g in present) g.$1],
  styleScores: [for (final g in present) g.$2],
  hasVocals: analysis.hasVocals,
  languageCode: analysis.languageCode,
  languageProbability: analysis.languageProbability,
  soundInstrument: scores,
);

/// The latest "Wrong tag?" pick (set or "don't tag") for [field], or null
/// when the field still shows the AI's guess.
LabelFix? _lastSheetFix(List<LabelFix> fixes, LabelField field) => fixes
    .where(
      (f) =>
          f.field == field && (f.action == LabelFixAction.set || f.action == LabelFixAction.clear),
    )
    .lastOrNull;

/// The model's language guess, unless the user said it is wrong.
String? _unsureGuess(SongAnalysisRow analysis, List<LabelFix> fixes) {
  final guess = analysis.languageCode;
  if (guess == null) return null;
  final isRejected = fixes.any(
    (f) =>
        f.field == LabelField.language &&
        f.action != LabelFixAction.set &&
        (f.value == guess || f.value == null),
  );
  return isRejected ? null : guess;
}

/// The same vocals rule as `computeLibraryLabels`: the latest vocals fix decides.
bool _isInstrumentalAfter(LabelFix fix, bool aiHasVocals) => switch (fix.action) {
  LabelFixAction.clear => true,
  LabelFixAction.set => fix.value == VocalsValue.instrumental,
  LabelFixAction.remove => fix.value == VocalsValue.voice,
  LabelFixAction.hide => !aiHasVocals,
};
