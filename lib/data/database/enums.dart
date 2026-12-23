/// Enums stored as text in the database. Their names are the stored values:
/// renaming one needs a migration.
library;

/// Where a song's tags came from.
enum AnalysisSource {
  /// Tags made on a computer, imported by a version before 1.4.0. Nothing makes these any more, but
  /// songs and backups that have them keep them.
  imported,

  /// Tagged on the phone.
  phone,
}

enum PlayOutcome { completed, skipped }

/// What kind of label a pinned label or a label count is. Mood and
/// Instrument labels are the yes/no tags of [TagFamily]; their label is the
/// tag's name (`party`, `piano`).
enum LabelKind { style, language, mood, instrument }

/// Which AI tag a user fix is about. Mood and Instrument fixes are a [TagFamily]'s.
///
/// [longFile] is not an AI tag: it is the user's answer to "Mix or one piece?" for a long file
/// (value `LongFileValue.mix` or `LongFileValue.onePiece`, `lib/data/logic/long_mix.dart`). It is
/// kept with the other fixes so Undo and backups treat it the same.
enum LabelField { style, language, vocals, bpm, key, longFile }

/// The yes/no tag families that sit beside styles and languages: Moods
/// (Relaxed, Happy … Party, Acoustic) and Instruments (Piano, Synth …). Their
/// user fixes live in `tag_family_fixes`.
enum TagFamily { mood, instrument }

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
