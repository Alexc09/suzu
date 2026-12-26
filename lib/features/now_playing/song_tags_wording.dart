import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/ai_tag_chip.dart';
import '../../core/l10n/key_name.dart';
import '../../core/l10n/language_name.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../data/database/enums.dart';
import '../../data/logic/long_mix.dart';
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
      languageNameInSentence(guessCode, l10n),
    ),
    LanguageNoSinging(removedWithInstrumental: true) => l10n.songInfoLanguageRemovedHint,
    LanguageHiddenByYou(:final code) => l10n.songInfoLanguageHiddenHint(
      languageNameInSentence(code, l10n),
    ),
    LanguageRemovedByYou(:final code) => l10n.stylesYouSaidNot(languageNameInSentence(code, l10n)),
    _ => null,
  };

  bool get isLanguageFixed => switch (language) {
    LanguageShown(:final isFixed) => isFixed,
    LanguageClearedByYou() => true,
    _ => false,
  };

  /// "120 BPM (medium)", "Mix" for a mix, or "Not tagged" after "don't tag"; null when the AI
  /// gave no tempo and the user set none (the row is hidden).
  String? tempoValue(AppLocalizations l10n) {
    if (isMix && !isTempoFixed) return l10n.songInfoMixValue;
    if (bpm == null || tempo == null) {
      return isTempoFixed ? l10n.songInfoNotTagged : null;
    }
    return l10n.nowPlayingTempo(bpm!, tempo!.name);
  }

  /// "C major", "Mix" for a mix, or "Not tagged" after "don't tag"; null hides the row.
  String? keyValue(AppLocalizations l10n) {
    if (isMix && !isKeyFixed) return l10n.songInfoMixValue;
    return switch (musicalKey) {
      final key? => keyText(l10n, key),
      null => isKeyFixed ? l10n.songInfoNotTagged : null,
    };
  }

  /// "Changes from song to song" under a mix's Tempo or Key ([field]); null otherwise.
  String? mixChangesHint(AppLocalizations l10n, LabelField field) {
    final isFixed = field == LabelField.bpm ? isTempoFixed : isKeyFixed;
    return isMix && !isFixed ? l10n.songInfoMixChanges : null;
  }

  /// The "Long file" row's value and small line; null hides the row (design §1k).
  ({String value, String hint})? longFileValue(AppLocalizations l10n) => longFile.rowValue(l10n);

  /// The Style hint on a mix: "A blend of the whole mix", with ", a rough guess" when the style
  /// is not fairly sure; null when the file is no mix or the style is the user's.
  String? mixStyleHint(AppLocalizations l10n) => switch (styleConfidence) {
    _ when !isMix => null,
    StyleConfidence.fixedByYou => null,
    StyleConfidence.sure => l10n.songInfoMixBlend,
    StyleConfidence.maybe || StyleConfidence.unsure => l10n.songInfoMixBlendRough,
  };

  /// The Mood hint on a mix; null when the file is no mix or the moods are the user's.
  String? mixMoodHint(AppLocalizations l10n) =>
      isMix && !moods.isFixed ? l10n.songInfoMixBlend : null;

  /// "Happy · Party", or "Not tagged" after "don't tag".
  String moodValue(AppLocalizations l10n) =>
      moods.tags.isEmpty ? l10n.songInfoNotTagged : _moodNames(l10n, moods.tags);

  /// The AI's moods, for "AI said: …" on a fixed row.
  String aiSaidMoods(AppLocalizations l10n) =>
      moods.aiTags.isEmpty ? l10n.tagFixUnknown : _moodNames(l10n, moods.aiTags);

  String _moodNames(AppLocalizations l10n, List<String> names) =>
      [for (final name in names) l10n.moodName(name)].join(l10n.songInfoMoodSeparator);

  /// Whether the user fixed [field] (the row shows "Fixed by you", "AI said"
  /// and Undo). A language taken away by "Instrumental" is not a language fix.
  bool isFixed(LabelField field) => switch (field) {
    LabelField.style => styleConfidence == StyleConfidence.fixedByYou,
    LabelField.vocals => isVocalsFixed,
    LabelField.language => isLanguageFixed,
    LabelField.bpm => isTempoFixed,
    LabelField.key => isKeyFixed,
    LabelField.longFile => longFile.isFixed,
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
      case LabelField.bpm when longFile.guess.isMix:
        return l10n.songInfoMixValue;
      case LabelField.bpm:
        final bpm = ai.bpm;
        return bpm == null ? unknown : l10n.songInfoBpm(bpm);
      case LabelField.key when longFile.guess.isMix:
        return l10n.songInfoMixValue;
      case LabelField.key:
        return switch (ai.musicalKey) {
          final key? => keyText(l10n, key),
          null => unknown,
        };
      case LabelField.longFile:
        return longFile.appSaid(l10n);
    }
  }

  String energyValue(AppLocalizations l10n) => l10n.nowPlayingEnergyLevel(switch (energyWord) {
    EnergyWord.calm => 'calm',
    EnergyWord.steady => 'steady',
    EnergyWord.energetic => 'energetic',
  });
}

/// The words of Song info's "Long file" row (design §1k), also for a song not analysed yet.
extension LongFileWording on LongFileState {
  /// The row's value and small line; null hides the row.
  ({String value, String hint})? rowValue(AppLocalizations l10n) {
    if (!isShown) return null;
    return isMix
        ? (value: l10n.songInfoLongFileMix, hint: l10n.songInfoLongFileMixHint)
        : (value: l10n.songInfoLongFileOnePiece, hint: l10n.songInfoLongFileOnePieceHint);
  }

  /// What the rule said, for "The app said: …" on a fixed row.
  String appSaid(AppLocalizations l10n) =>
      guess.isMix ? l10n.songInfoLongFileMix : l10n.songInfoLongFileOnePiece;
}
