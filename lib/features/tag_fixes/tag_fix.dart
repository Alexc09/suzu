import 'package:flutter/foundation.dart';
import 'package:music_player/data/database/app_database.dart' show LabelFix;
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/long_mix.dart';

/// What the user picked in a "Wrong tag?" sheet (spec §4.12).
@immutable
sealed class TagChoice {
  const TagChoice();

  /// The tag field the choice is about (for the snapshot used by Undo).
  LabelField get field;
}

/// The right style, or null for "None of these / don't tag". The same style under either of its
/// groups is the same choice (`isSameStyle`).
final class StyleChoice extends TagChoice {
  const StyleChoice(this.styleLabel);
  final String? styleLabel;
  @override
  bool operator ==(Object other) => other is StyleChoice && other._identity == _identity;
  @override
  int get hashCode => Object.hash(StyleChoice, _identity);

  String? get _identity => switch (styleLabel) {
    final label? => styleIdentity(label),
    null => null,
  };
  @override
  LabelField get field => LabelField.style;
}

/// The right language code, or null for "don't tag".
final class LanguageChoice extends TagChoice {
  const LanguageChoice(this.languageCode);
  final String? languageCode;
  @override
  bool operator ==(Object other) => other is LanguageChoice && other.languageCode == languageCode;
  @override
  int get hashCode => Object.hash(LanguageChoice, languageCode);
  @override
  LabelField get field => LabelField.language;
}

/// "Has singing" ([hasSinging] true), "Instrumental" (false), or "don't tag"
/// (null; the label rules then count the song as having no singing).
final class VoiceChoice extends TagChoice {
  const VoiceChoice({required this.hasSinging});
  final bool? hasSinging;
  @override
  bool operator ==(Object other) => other is VoiceChoice && other.hasSinging == hasSinging;
  @override
  int get hashCode => Object.hash(VoiceChoice, hasSinging);
  @override
  LabelField get field => LabelField.vocals;
}

/// Tempo in BPM, or null for "don't tag".
final class TempoChoice extends TagChoice {
  const TempoChoice(this.bpm);
  final int? bpm;
  @override
  bool operator ==(Object other) => other is TempoChoice && other.bpm == bpm;
  @override
  int get hashCode => Object.hash(TempoChoice, bpm);
  @override
  LabelField get field => LabelField.bpm;
}

/// A key like "C# major", or null for "don't tag".
final class KeyChoice extends TagChoice {
  const KeyChoice(this.musicalKey);
  final String? musicalKey;
  @override
  bool operator ==(Object other) => other is KeyChoice && other.musicalKey == musicalKey;
  @override
  int get hashCode => Object.hash(KeyChoice, musicalKey);
  @override
  LabelField get field => LabelField.key;
}

/// "This is a mix" ([isMix] true) or "This is one piece" (false) for a long file (design §1k).
/// It has no "None of these".
final class LongFileChoice extends TagChoice {
  const LongFileChoice({required this.isMix});
  final bool isMix;
  @override
  bool operator ==(Object other) => other is LongFileChoice && other.isMix == isMix;
  @override
  int get hashCode => Object.hash(LongFileChoice, isMix);
  @override
  LabelField get field => LabelField.longFile;
}

/// Whether the choice takes a wrong tag away without naming the right one.
/// Only those offer "Fix similar songs too?" (spec §6.9).
bool removesTag(TagChoice choice) => switch (choice) {
  StyleChoice(:final styleLabel) => styleLabel == null,
  LanguageChoice(:final languageCode) => languageCode == null,
  VoiceChoice(:final hasSinging) => hasSinging == false,
  TempoChoice() || KeyChoice() || LongFileChoice() => false,
};

/// The fixes that make [choice] true for [songId], in the order to save
/// them, and the fields they touch.
///
/// - A style pick counts the song only under that style: "don't tag" first
///   clears the AI's styles, then the pick is added (spec §6.7).
/// - "Instrumental" also removes the language (linked fix 1, spec §6.8); the
///   label rules clear it, and the language field is part of the snapshot so
///   Undo brings both back.
/// - A language on a song the AI called instrumental also marks it as having
///   singing (linked fix 2).
({List<UserLabelFix> fixes, Set<LabelField> fields}) fixesFor(
  int songId,
  TagChoice choice, {
  required bool aiHasVocals,
}) {
  UserLabelFix fix(LabelField field, LabelFixAction action, [String? value]) =>
      UserLabelFix(songId: songId, field: field, action: action, value: value);
  UserLabelFix setOrClear(LabelField field, String? value) =>
      value == null ? fix(field, LabelFixAction.clear) : fix(field, LabelFixAction.set, value);

  switch (choice) {
    case StyleChoice(:final styleLabel):
      return (
        fixes: [
          fix(LabelField.style, LabelFixAction.clear),
          ?_set(fix, LabelField.style, styleLabel),
        ],
        fields: {LabelField.style},
      );
    case LanguageChoice(:final languageCode):
      return (
        fixes: [
          setOrClear(LabelField.language, languageCode),
          if (languageCode != null && !aiHasVocals)
            fix(LabelField.vocals, LabelFixAction.set, VocalsValue.voice),
        ],
        // Setting a language may also change the voice; clearing it leaves the voice alone.
        fields: {LabelField.language, if (languageCode != null) LabelField.vocals},
      );
    case VoiceChoice(:final hasSinging):
      return (
        fixes: [
          switch (hasSinging) {
            null => fix(LabelField.vocals, LabelFixAction.clear),
            true => fix(LabelField.vocals, LabelFixAction.set, VocalsValue.voice),
            false => fix(LabelField.vocals, LabelFixAction.set, VocalsValue.instrumental),
          },
        ],
        // "Instrumental" and "don't tag" take the language away, so a language fix goes too.
        fields: {LabelField.vocals, if (hasSinging != true) LabelField.language},
      );
    case TempoChoice(:final bpm):
      return (fixes: [setOrClear(LabelField.bpm, bpm?.toString())], fields: {LabelField.bpm});
    case KeyChoice(:final musicalKey):
      return (fixes: [setOrClear(LabelField.key, musicalKey)], fields: {LabelField.key});
    case LongFileChoice(:final isMix):
      return (
        fixes: [
          fix(
            LabelField.longFile,
            LabelFixAction.set,
            isMix ? LongFileValue.mix : LongFileValue.onePiece,
          ),
        ],
        fields: {LabelField.longFile},
      );
  }
}

UserLabelFix? _set(
  UserLabelFix Function(LabelField, LabelFixAction, [String?]) fix,
  LabelField field,
  String? value,
) => value == null ? null : fix(field, LabelFixAction.set, value);

/// The choice the user's own fixes in [fixes] (oldest first) make for
/// [field], or null when the field still shows the AI's guess. "Not K-pop"
/// fixes from label pages are not a sheet choice and are skipped.
TagChoice? currentChoice(LabelField field, List<UserLabelFix> fixes) {
  final last = fixes
      .where(
        (f) =>
            f.field == field &&
            (f.action == LabelFixAction.set || f.action == LabelFixAction.clear),
      )
      .lastOrNull;
  if (last == null) return null;
  // A style pick is saved as "clear, then set"; any set means a picked style.
  final value = last.action == LabelFixAction.set ? last.value : null;
  return switch (field) {
    LabelField.style => StyleChoice(value),
    LabelField.language => LanguageChoice(value),
    LabelField.vocals => VoiceChoice(hasSinging: value == null ? null : value == VocalsValue.voice),
    LabelField.bpm => TempoChoice(value == null ? null : int.tryParse(value)),
    LabelField.key => KeyChoice(value),
    LabelField.longFile => switch (value) {
      LongFileValue.mix => const LongFileChoice(isMix: true),
      LongFileValue.onePiece => const LongFileChoice(isMix: false),
      _ => null,
    },
  };
}

/// The fixes of [songFixes] (one song's, oldest first) that "Back to the AI's guess" takes away
/// for [field] (spec §6.8: undoing one side of a linked fix undoes the other):
///
/// - The picks and "don't tag" of [field] itself. For a style also "Not K-pop" from a label page,
///   because Song info marks it "Fixed by you".
/// - Giving a language to a song that the AI called instrumental also marked it as sung. Going back
///   on the language takes that "Has singing" away, and going back on the voice takes the language
///   away that brought it. A language set apart from the voice stays.
List<LabelFix> fixesUndoneWithField(
  LabelField field,
  List<LabelFix> songFixes, {
  required bool aiHasVocals,
}) {
  final linkedLanguageIds = {
    if (field == LabelField.vocals && !aiHasVocals)
      for (final (index, fix) in songFixes.indexed)
        if (index > 0 && _isSavedWith(songFixes[index - 1], fix)) songFixes[index - 1].id,
  };
  bool isUndone(LabelFix fix) {
    if (fix.field == field) {
      return switch (fix.action) {
        LabelFixAction.set || LabelFixAction.clear => true,
        LabelFixAction.remove => field == LabelField.style,
        LabelFixAction.hide => false,
      };
    }
    if (field == LabelField.language) return !aiHasVocals && _isHasSinging(fix);
    return linkedLanguageIds.contains(fix.id);
  }

  return [
    for (final fix in songFixes)
      if (isUndone(fix)) fix,
  ];
}

bool _isHasSinging(LabelFix fix) =>
    fix.field == LabelField.vocals &&
    fix.action == LabelFixAction.set &&
    fix.value == VocalsValue.voice;

/// The database keeps whole seconds, so one save can cross into the next one.
const Duration _oneSave = Duration(seconds: 1);

/// Whether [language] and [voice] are the two fixes that one language pick saved ([fixesFor]):
/// right after each other and at the same time.
bool _isSavedWith(LabelFix language, LabelFix voice) =>
    language.field == LabelField.language &&
    language.action == LabelFixAction.set &&
    _isHasSinging(voice) &&
    voice.id == language.id + 1 &&
    voice.createdAt.difference(language.createdAt) <= _oneSave;
