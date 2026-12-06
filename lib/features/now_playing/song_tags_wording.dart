import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/ai_tag_chip.dart';
import '../../core/l10n/language_name.dart';
import '../../data/database/enums.dart';
import 'song_tags.dart';

/// The words for [SongTags], in one place for the chip and Song info.
extension SongTagsWording on SongTags {
  AiTagConfidence get chipConfidence => switch (styleConfidence) {
    StyleConfidence.sure => AiTagConfidence.sure,
    StyleConfidence.maybe => AiTagConfidence.maybe,
    StyleConfidence.unsure => AiTagConfidence.unsure,
    StyleConfidence.fixedByYou => AiTagConfidence.fixedByYou,
  };

  /// "Sounds like: Pop · K-pop", "Maybe Pop · K-pop" or "Unsure" (the row is already "Style").
  String styleValue(AppLocalizations l10n) {
    final names = styleNames.join(l10n.nowPlayingStyleSeparator);
    return switch (styleConfidence) {
      StyleConfidence.fixedByYou when styleNames.isEmpty => l10n.songInfoNoStyle,
      StyleConfidence.sure || StyleConfidence.fixedByYou => l10n.aiTagSure(names),
      StyleConfidence.maybe => l10n.aiTagMaybe(names),
      StyleConfidence.unsure => l10n.nowPlayingStyleUnsure,
    };
  }

  /// "Fairly sure", "Not sure, a rough guess", "Too unsure to name"; null for a fixed style.
  String? styleHint(AppLocalizations l10n) => switch (styleConfidence) {
    StyleConfidence.sure => l10n.nowPlayingHintSure,
    StyleConfidence.maybe => l10n.nowPlayingHintMaybe,
    StyleConfidence.unsure => l10n.nowPlayingHintUnsure,
    StyleConfidence.fixedByYou => null,
  };

  String voiceValue(AppLocalizations l10n) => isVocalsCleared
      ? l10n.songInfoNotTagged
      : hasVocals
      ? l10n.nowPlayingVocals
      : l10n.nowPlayingInstrumental;

  String languageValue(AppLocalizations l10n) => switch (language) {
    LanguageShown(:final code) => languageName(code, l10n),
    LanguageUnsure() => l10n.nowPlayingLanguageUnsure,
    LanguageNoSinging() => l10n.nowPlayingNoSinging,
    LanguageClearedByYou() => l10n.songInfoNoLanguage,
    LanguageHiddenByYou() => l10n.songInfoLanguageNotShown,
    LanguageRemovedByYou() => l10n.tagFixUnknown,
  };

  /// "Maybe Khmer, too unsure to show", "You hid Japanese. …", "You said: not
  /// Japanese" or "Removed when you marked it Instrumental"; null when there
  /// is nothing to explain.
  String? languageHint(AppLocalizations l10n) => switch (language) {
    LanguageUnsure(:final guessCode?) => l10n.nowPlayingLanguageMaybe(
      languageName(guessCode, l10n),
    ),
    LanguageNoSinging(removedWithInstrumental: true) => l10n.songInfoLanguageRemovedHint,
    LanguageHiddenByYou(:final code) => l10n.songInfoLanguageHiddenHint(languageName(code, l10n)),
    LanguageRemovedByYou(:final code) => l10n.stylesYouSaidNot(languageName(code, l10n)),
    _ => null,
  };

  bool get isLanguageFixed => switch (language) {
    LanguageShown(:final isFixed) => isFixed,
    LanguageClearedByYou() => true,
    _ => false,
  };

  /// "120 BPM (medium)", or "Not tagged" after "don't tag"; null when the AI
  /// gave no tempo and the user set none (the row is hidden).
  String? tempoValue(AppLocalizations l10n) {
    if (bpm == null || tempo == null) {
      return isTempoFixed ? l10n.songInfoNotTagged : null;
    }
    return l10n.nowPlayingTempo(bpm!, tempo!.name);
  }

  /// "C major", or "Not tagged" after "don't tag"; null hides the row.
  String? keyValue(AppLocalizations l10n) =>
      musicalKey ?? (isKeyFixed ? l10n.songInfoNotTagged : null);

  /// The user's mood ("Happy", "Not tagged"), else the AI's mood line.
  String moodValue(AppLocalizations l10n) {
    if (isMoodFixed) {
      final fixed = fixedMood;
      return fixed == null ? l10n.songInfoNotTagged : l10n.nowPlayingMoodNameStart(fixed.name);
    }
    return _aiMoodValue(l10n);
  }

  /// Whether the user fixed [field] (the row shows "Fixed by you", "AI said"
  /// and Undo). A language taken away by "Instrumental" is not a language fix.
  bool isFixed(LabelField field) => switch (field) {
    LabelField.style => styleConfidence == StyleConfidence.fixedByYou,
    LabelField.vocals => isVocalsFixed,
    LabelField.language => isLanguageFixed,
    LabelField.bpm => isTempoFixed,
    LabelField.key => isKeyFixed,
    LabelField.mood => isMoodFixed,
  };

  /// What the AI said for [field], for "AI said: …" on a fixed row.
  String aiSaid(AppLocalizations l10n, LabelField field) {
    final unknown = l10n.tagFixUnknown;
    switch (field) {
      case LabelField.style:
        return ai.styleName ?? unknown;
      case LabelField.vocals:
        return ai.hasVocals ? l10n.nowPlayingVocals : l10n.nowPlayingInstrumental;
      case LabelField.language:
        if (!ai.hasVocals) return l10n.nowPlayingNoSinging;
        final code = ai.languageCode;
        return code == null ? unknown : languageName(code, l10n);
      case LabelField.bpm:
        final bpm = ai.bpm;
        return bpm == null ? unknown : l10n.songInfoBpm(bpm);
      case LabelField.key:
        return ai.musicalKey ?? unknown;
      case LabelField.mood:
        return _aiMoodValue(l10n);
    }
  }

  String _aiMoodValue(AppLocalizations l10n) {
    final first = switch (moodLevel) {
      MoodLevel.very => l10n.nowPlayingMoodVery(l10n.nowPlayingMoodName(mood.name)),
      MoodLevel.plain => l10n.nowPlayingMoodNameStart(mood.name),
      MoodLevel.aBit => l10n.nowPlayingMoodABit(l10n.nowPlayingMoodName(mood.name)),
    };
    return l10n.nowPlayingMoodWithSecond(first, l10n.nowPlayingMoodName(secondMood.name));
  }

  String energyValue(AppLocalizations l10n) => l10n.nowPlayingEnergyLevel(switch (energyWord) {
    EnergyWord.calm => 'calm',
    EnergyWord.steady => 'steady',
    EnergyWord.energetic => 'energetic',
  });
}
