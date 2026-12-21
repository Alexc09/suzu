import '../../core/l10n/app_localizations.dart';
import 'home_state.dart';

/// A Home mix row's title: "Energetic · Paper Lanterns, Ember Road & more", with the style after
/// the mood when another mix has the same mood ("Energetic K-pop · …"), and no "& more" when the
/// names are all its songs. With no name at all (every song title blank) it is the mood alone,
/// never "Calm ·  & more".
String homeMixTitle(AppLocalizations l10n, HomeMixRow mix) {
  final mood = homeMixMoodName(l10n, mix);
  if (mix.names.isEmpty) return mood;
  final names = mix.names.join(l10n.homeMixNamesSeparator);
  return mix.songCount <= mix.names.length
      ? l10n.homeMixTitleAllNamed(mood, names)
      : l10n.homeMixTitle(mood, names);
}

/// A Home mix's mood, with its style when another mix has the same mood: "Calm Soundtrack". The
/// "Playing from" name, which leaves out the song names of [homeMixTitle].
String homeMixMoodName(AppLocalizations l10n, HomeMixRow mix) {
  final moodWord = mix.mood == MixMood.calm ? l10n.mixMoodCalm : l10n.mixMoodEnergetic;
  return mix.styleWord == null ? moodWord : l10n.mixMoodWithStyle(moodWord, mix.styleWord!);
}
