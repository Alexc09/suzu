/// Enums stored as text in the database. Their names are the stored values:
/// renaming one needs a migration.
library;

/// Where a song's tags came from.
enum AnalysisSource {
  /// Saved tags made on a computer and imported (milestone 1).
  imported,

  /// Tagged on the phone.
  phone,
}

enum PlayOutcome { completed, skipped }

/// What kind of label a pinned label or a label count is. Sound and
/// Instrument labels are the yes/no tags of [TagFamily]; their label is the
/// tag's name (`party`, `piano`).
enum LabelKind { style, language, sound, instrument }

/// Which AI tag a user fix is about.
enum LabelField { style, language, vocals, mood, bpm, key }

/// The yes/no tag families that sit beside styles and languages: Sound
/// (Party, Acoustic, Electronic) and Instruments (Piano, Synth …). Their
/// user fixes live in `tag_family_fixes`.
enum TagFamily { sound, instrument }

enum LabelFixAction {
  /// "Not K-pop": the song no longer counts under `value`.
  remove,

  /// The user picked the right value: the song counts under `value`
  /// (for single-value fields it replaces the AI's value).
  set,

  /// "Don't tag": the song has no value for this field.
  clear,

  /// "Hide this label": library-wide, `songId` is null.
  hide,
}
