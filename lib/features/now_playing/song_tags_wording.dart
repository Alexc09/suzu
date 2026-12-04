import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/ai_tag_chip.dart';
import '../../data/logic/whisper_languages.dart';
import 'song_tags.dart';

/// The words for [SongTags], in one place for the chip and Song info.
extension SongTagsWording on SongTags {
  AiTagConfidence get chipConfidence => switch (styleConfidence) {
    StyleConfidence.sure => AiTagConfidence.sure,
    StyleConfidence.maybe => AiTagConfidence.maybe,
    StyleConfidence.unsure => AiTagConfidence.unsure,
    StyleConfidence.fixedByYou => AiTagConfidence.fixedByYou,
  };

  /// "Sounds like: Pop · K-pop", "Maybe Pop · K-pop" or "Style: unsure".
  String styleValue(AppLocalizations l10n) {
    final names = styleNames.join(l10n.nowPlayingStyleSeparator);
    return switch (styleConfidence) {
      StyleConfidence.sure ||
      StyleConfidence.fixedByYou => l10n.aiTagSure(names),
      StyleConfidence.maybe => l10n.aiTagMaybe(names),
      StyleConfidence.unsure => l10n.aiTagUnsure,
    };
  }

  /// "Fairly sure", "Not sure, a rough guess", "Too unsure to name"; null for a fixed style.
  String? styleHint(AppLocalizations l10n) => switch (styleConfidence) {
    StyleConfidence.sure => l10n.nowPlayingHintSure,
    StyleConfidence.maybe => l10n.nowPlayingHintMaybe,
    StyleConfidence.unsure => l10n.nowPlayingHintUnsure,
    StyleConfidence.fixedByYou => null,
  };

  String voiceValue(AppLocalizations l10n) =>
      hasVocals ? l10n.nowPlayingVocals : l10n.nowPlayingInstrumental;

  String languageValue(AppLocalizations l10n) => switch (language) {
    LanguageShown(:final code) => whisperLanguageName(code),
    LanguageUnsure() => l10n.nowPlayingLanguageUnsure,
    LanguageNoSinging() => l10n.nowPlayingNoSinging,
  };

  /// "Maybe Khmer, too unsure to show"; null when there is no weak guess to mention.
  String? languageHint(AppLocalizations l10n) => switch (language) {
    LanguageUnsure(:final guessCode?) => l10n.nowPlayingLanguageMaybe(
      whisperLanguageName(guessCode),
    ),
    _ => null,
  };

  bool get isLanguageFixed => switch (language) {
    LanguageShown(:final isFixed) => isFixed,
    _ => false,
  };

  String? tempoValue(AppLocalizations l10n) {
    if (bpm == null || tempo == null) return null;
    return l10n.nowPlayingTempo(bpm!, tempo!.name);
  }

  String moodValue(AppLocalizations l10n) {
    final first = switch (moodLevel) {
      MoodLevel.very => l10n.nowPlayingMoodVery(
        l10n.nowPlayingMoodName(mood.name),
      ),
      MoodLevel.plain => l10n.nowPlayingMoodNameStart(mood.name),
      MoodLevel.aBit => l10n.nowPlayingMoodABit(
        l10n.nowPlayingMoodName(mood.name),
      ),
    };
    return l10n.nowPlayingMoodWithSecond(
      first,
      l10n.nowPlayingMoodName(secondMood.name),
    );
  }

  String energyValue(AppLocalizations l10n) =>
      l10n.nowPlayingEnergyLevel(switch (energyWord) {
        EnergyWord.calm => 'calm',
        EnergyWord.steady => 'steady',
        EnergyWord.energetic => 'energetic',
      });
}
