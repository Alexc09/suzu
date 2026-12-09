import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';

import 'tag_fix.dart';
import 'wrong_tag_data.dart';
import 'wrong_tag_options.dart';

/// How the "Wrong tag?" screens word tags and fixes (spec §4.12, §6.2–6.5).
/// Pure functions over [AppLocalizations], so they are tested without the UI.

/// Percent shown for a 0–1 score.
int percentOf(double score) => (score * 100).round();

/// "C# major" in the user's language; the stored text when it can't be read.
String keyText(AppLocalizations l10n, String musicalKey) {
  final key = parseKey(musicalKey);
  if (key == null) return musicalKey;
  return l10n.tagFixKeyValue(noteText(l10n, key.note), key.scale.name);
}

/// A key note's name ("C#" is selected as "Cs" in the ARB).
String noteText(AppLocalizations l10n, String note) =>
    l10n.tagFixNoteName(note.replaceAll('#', 's'));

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
      return code == null ? l10n.tagFixUnknown : languageName(code, l10n);
    case LabelField.vocals:
      return data.aiHasVocals ? l10n.tagFixHasSinging : l10n.tagFixInstrumental;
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
    case LabelField.longFile:
      return data.longFileGuess.isMix ? l10n.songInfoLongFileMix : l10n.songInfoLongFileOnePiece;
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
      languageName(languageCode, l10n),
    ),
    VoiceChoice(hasSinging: true) => l10n.tagFixMarkedSinging,
    VoiceChoice(hasSinging: false) =>
      hadLanguage
          ? l10n.tagFixMarkedInstrumentalLanguageToo
          : l10n.tagFixMarkedInstrumental,
    TempoChoice(:final bpm?) => l10n.tagFixTempoSet(bpm),
    KeyChoice(:final musicalKey?) => l10n.tagFixKeySet(
      keyText(l10n, musicalKey),
    ),
    LongFileChoice(:final isMix) => isMix ? l10n.tagFixMarkedMix : l10n.tagFixMarkedOnePiece,
    _ => removed(),
  };
}
