import '../database/enums.dart';
import 'mood_instrument_tags.dart';

/// Saved data from before 2026-12-07, when a song had one mood and Party, Acoustic and Electronic
/// were "sound" tags. Party and Acoustic are moods now; Electronic is not shown any more (Style
/// covers it). Used by the database step to version 7 and when an older backup is read, so both
/// give the same result. Old smart playlist rules are read in `smart_rules.dart`.

/// The stored name of the old tag kind: a fix's family, a pin's kind and a rule's field.
const String oldSoundKindName = 'sound';

/// The stored field name of the old one-mood fixes in `label_fixes`.
const String oldMoodFieldName = 'mood';

/// The old sound tag that is no mood.
const String oldElectronicTag = 'electronic';

/// The mood an old sound tag is now; null for Electronic and unknown names.
SongMood? moodOfOldSoundTag(String? tag) => switch (tag) {
  'party' => SongMood.party,
  'acoustic' => SongMood.acoustic,
  _ => null,
};

/// What a mood fix does: the rest (song, time) stays as it was.
typedef MoodFixStep = ({LabelFixAction action, String? value});

/// An old sound fix as mood fixes: "don't tag" only ever took Party and Acoustic away, so it
/// leaves the other four to the AI. A fix of Electronic is gone.
List<MoodFixStep> moodFixesOfOldSoundFix(LabelFixAction action, String? tag) {
  if (action == LabelFixAction.clear) {
    return [(action: action, value: MoodPart.partyAndAcoustic.name)];
  }
  final mood = moodOfOldSoundTag(tag);
  return [if (mood != null) (action: action, value: mood.name)];
}

/// An old mood fix as mood fixes. The song had one mood, so the one the user set replaces the
/// other three of the first four; Party and Acoustic stay as they were.
List<MoodFixStep> moodFixesOfOldMoodFix(LabelFixAction action, String? mood) {
  final clearFirstFour = (action: LabelFixAction.clear, value: MoodPart.firstFour.name);
  final isKnown = SongMood.firstFour.any((m) => m.name == mood);
  return switch (action) {
    LabelFixAction.clear => [clearFirstFour],
    LabelFixAction.set when isKnown => [clearFirstFour, (action: action, value: mood)],
    LabelFixAction.remove when isKnown => [(action: action, value: mood)],
    // Moods could not be hidden, and an unknown mood changed nothing.
    _ => const [],
  };
}
