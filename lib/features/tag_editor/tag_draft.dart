import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../../data/tag_edit/song_tag_row.dart';
import 'tag_field.dart';

/// What the user changed in the editor and has not saved yet (design `ed.draft`).
@immutable
class TagDraft {
  const TagDraft({
    this.texts = const {},
    this.names = const {},
    this.joined = const {},
    this.splitEach = const {},
  });

  /// Text typed into a field. A field without an entry keeps each song's own value.
  final Map<TagField, String> texts;

  /// Artist or genre names the user split one value into (the chip field).
  final Map<TagField, List<String>> names;

  /// Artist or genre fields whose several names the user joined into one ("Join into one name").
  /// Their text is in [texts].
  final Set<TagField> joined;

  /// Artist or genre fields whose "Split each one" is on (several songs).
  final Set<TagField> splitEach;

  bool get isEmpty => texts.isEmpty && names.isEmpty && joined.isEmpty && splitEach.isEmpty;

  TagDraft _copy({
    Map<TagField, String>? texts,
    Map<TagField, List<String>>? names,
    Set<TagField>? joined,
    Set<TagField>? splitEach,
  }) => TagDraft(
    texts: Map.unmodifiable(texts ?? this.texts),
    names: Map.unmodifiable(names ?? this.names),
    joined: Set.unmodifiable(joined ?? this.joined),
    splitEach: Set.unmodifiable(splitEach ?? this.splitEach),
  );

  /// The user typed [text]. Typing a song's own value back (one value for all), or clearing a
  /// field with different values, drops the change. Typing ends "Split each one".
  TagDraft withTyped(TagField field, String text, {required String? sameText}) {
    final isUnchanged = sameText != null ? text == sameText : text.isEmpty;
    final newTexts = {...texts}..remove(field);
    // A joined field stays changed even when its text matches: the file's names become one.
    if (!isUnchanged || joined.contains(field)) newTexts[field] = text;
    return _copy(texts: newTexts, splitEach: {...splitEach}..remove(field));
  }

  /// The field's undo button: back to each song's own value.
  TagDraft withReverted(TagField field) =>
      _copy(texts: {...texts}..remove(field), joined: {...joined}..remove(field));

  /// "Split into N artists" / "Split": the field becomes these names.
  TagDraft withSplit(TagField field, List<String> splitNames) => _copy(
    names: {...names, field: List.unmodifiable(splitNames)},
    texts: {...texts}..remove(field),
    joined: {...joined}..remove(field),
  );

  /// "Join into one name". [fileHasNames] says whether the file itself holds several names:
  /// then they become one, else the split the user made is dropped.
  TagDraft withJoined(TagField field, List<String> shownNames, {required bool fileHasNames}) {
    if (!fileHasNames) return _copy(names: {...names}..remove(field));
    return _copy(
      names: {...names}..remove(field),
      texts: {...texts, field: shownNames.join(tagValueJoiner)},
      joined: {...joined, field},
    );
  }

  /// "Split each one" on, or "Don’t split".
  TagDraft withSplitEach(TagField field, {required bool isOn}) =>
      _copy(splitEach: isOn ? {...splitEach, field} : ({...splitEach}..remove(field)));

  static const _equality = DeepCollectionEquality();

  @override
  bool operator ==(Object other) =>
      other is TagDraft &&
      _equality.equals(other.texts, texts) &&
      _equality.equals(other.names, names) &&
      _equality.equals(other.joined, joined) &&
      _equality.equals(other.splitEach, splitEach);

  @override
  int get hashCode => _equality.hash([texts, names, joined, splitEach]);
}
