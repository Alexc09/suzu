import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../core/widgets/mix_card.dart' as card;
import 'mixes_view_model.dart';

/// Words for a mix, from [MixView] facts. Kept apart from the widgets so every place names a mix
/// the same way.
extension MixWording on MixView {
  /// "Paper Lanterns, Ember Road & more"; no "& more" when the names are all its songs.
  String namesTitle(AppLocalizations l10n) {
    final joined = names.join(l10n.mixesNamesSeparator);
    return _namesAll ? joined : l10n.mixesNamesTitle(joined);
  }

  /// "Energetic · Paper Lanterns, Ember Road & more", or "Energetic K-pop · …" when another mix
  /// has the same mood.
  String fullTitle(AppLocalizations l10n) {
    final joined = names.join(l10n.mixesNamesSeparator);
    final mood = moodName(l10n);
    return _namesAll
        ? l10n.mixesFullTitleAllNamed(mood, joined)
        : l10n.mixesFullTitle(mood, joined);
  }

  /// "Energetic", or "Energetic K-pop" when another mix has the same mood: the "Playing from"
  /// name, without the song names of [fullTitle].
  String moodName(AppLocalizations l10n) => styleWord == null
      ? moodWord(l10n)
      : l10n.mixMoodWithStyle(moodWord(l10n), styleWord!.displayName);

  bool get _namesAll => songIds.length <= names.length;

  String moodWord(AppLocalizations l10n) =>
      mood == MixMood.calm ? l10n.mixMoodCalm : l10n.mixMoodEnergetic;

  card.MixMood get cardMood => mood == MixMood.calm ? card.MixMood.calm : card.MixMood.energetic;

  /// "Sounds like J-pop, Trance · mostly Japanese", or null when no guess covers enough songs.
  String? guessLine(AppLocalizations l10n) {
    const shownStyles = 2;
    final styles = styleGuesses
        .take(shownStyles)
        .map((g) => g.displayName)
        .join(l10n.mixesStylesSeparator);
    final languageGuess = languageGuesses.firstOrNull;
    final language = languageGuess == null
        ? null
        : languageNameInSentence(languageGuess.label, l10n);
    if (styles.isEmpty && language == null) return null;
    if (language == null) return l10n.mixesGuessStyles(styles);
    if (styles.isEmpty) return l10n.mixesGuessLanguage(language);
    return l10n.mixesGuessStylesAndLanguage(styles, language);
  }
}
