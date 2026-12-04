import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/whisper_languages.dart';

import 'tag_fix.dart';
import 'wrong_tag_data.dart';
import 'wrong_tag_options.dart';

/// How the "Wrong tag?" screens word tags and fixes (spec §4.12, §6.2–6.5).
/// Pure functions over [AppLocalizations], so they are tested without the UI.

/// Percent shown for a 0–1 score.
int percentOf(double score) => (score * 100).round();

/// The language name. Comes from the Whisper list until language names move
/// to the ARB files (screen report).
String languageName(String code) => whisperLanguageName(code);

/// "C# major" in the user's language; the stored text when it can't be read.
String keyText(AppLocalizations l10n, String musicalKey) {
  final key = parseKey(musicalKey);
  if (key == null) return musicalKey;
  return l10n.tagFixKeyValue(noteText(l10n, key.note), key.scale.name);
}

/// A key note's name ("C#" is selected as "Cs" in the ARB).
String noteText(AppLocalizations l10n, String note) =>
    l10n.tagFixNoteName(note.replaceAll('#', 's'));

/// "Very relaxed", "Relaxed" or "A bit relaxed" (spec §6.4).
String moodStrengthText(
  AppLocalizations l10n,
  Mood mood,
  double score,
  WrongTagData data,
) {
  final tuning = data.tagTuning;
  if (score >= tuning.moodVeryFrom) {
    return l10n.tagFixMoodVery(l10n.tagFixMoodLower(mood.name));
  }
  if (score >= tuning.moodPlainFrom) return l10n.tagFixMood(mood.name);
  return l10n.tagFixMoodABit(l10n.tagFixMoodLower(mood.name));
}

/// "Relaxed, also happy" (spec §6.4).
String moodGuessText(AppLocalizations l10n, WrongTagData data) {
  final moods = data.moodsByStrength;
  final first = moods.first;
  return l10n.tagFixMoodAlso(
    moodStrengthText(l10n, first, data.moodScores[first]!, data),
    l10n.tagFixMoodLower(moods[1].name),
  );
}

/// "Tempo 123 BPM (medium)" (spec §6.5).
String tempoText(AppLocalizations l10n, int bpm, WrongTagData data) {
  final tuning = data.tagTuning;
  final speed = bpm >= tuning.tempoFastFromBpm
      ? 'fast'
      : bpm >= tuning.tempoMediumFromBpm
      ? 'medium'
      : 'slow';
  return l10n.tagFixTempoGuess(bpm, speed);
}

/// The value a field shows with the AI's guess alone, for "AI said: …".
String aiGuessText(AppLocalizations l10n, WrongTagData data, LabelField field) {
  switch (field) {
    case LabelField.style:
      final best = data.styleGuesses.firstOrNull;
      return best == null ? l10n.tagFixUnknown : shortStyleName(best.label);
    case LabelField.language:
      if (!data.aiHasVocals) return l10n.tagFixNoSinging;
      final code = data.aiLanguageCode;
      return code == null ? l10n.tagFixUnknown : languageName(code);
    case LabelField.vocals:
      return data.aiHasVocals ? l10n.tagFixHasSinging : l10n.tagFixInstrumental;
    case LabelField.mood:
      return moodGuessText(l10n, data);
    case LabelField.bpm:
      final bpm = data.aiBpm;
      return bpm == null
          ? l10n.tagFixUnknown
          : tempoText(l10n, bpm.round(), data);
    case LabelField.key:
      final key = data.aiMusicalKey;
      return key == null
          ? l10n.tagFixUnknown
          : l10n.tagFixKeyGuess(keyText(l10n, key));
  }
}

/// The snackbar after a fix (spec §4.12): "Style set to J-pop",
/// "Marked Instrumental. Language removed too.", "Tempo tag removed" …
/// [hadLanguage] says whether the song showed a language before the fix.
String fixDoneText(
  AppLocalizations l10n,
  TagChoice choice, {
  required bool hadLanguage,
}) {
  String removed() => l10n.tagFixTagRemoved(choice.field.name);
  return switch (choice) {
    StyleChoice(:final styleLabel?) => l10n.tagFixStyleSet(
      shortStyleName(styleLabel),
    ),
    LanguageChoice(:final languageCode?) => l10n.tagFixLanguageSet(
      languageName(languageCode),
    ),
    VoiceChoice(hasSinging: true) => l10n.tagFixMarkedSinging,
    VoiceChoice(hasSinging: false) =>
      hadLanguage
          ? l10n.tagFixMarkedInstrumentalLanguageToo
          : l10n.tagFixMarkedInstrumental,
    MoodChoice(:final mood?) => l10n.tagFixMoodSet(l10n.tagFixMood(mood)),
    TempoChoice(:final bpm?) => l10n.tagFixTempoSet(bpm),
    KeyChoice(:final musicalKey?) => l10n.tagFixKeySet(
      keyText(l10n, musicalKey),
    ),
    _ => removed(),
  };
}
