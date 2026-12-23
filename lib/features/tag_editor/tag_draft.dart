import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../../data/tag_edit/song_tag_row.dart';
import '../../platform/tag_editor_service.dart';
import 'tag_field.dart';

/// What the user chose in the Cover section. No draft keeps each song's cover.
sealed class CoverDraft {
  const CoverDraft();
}

/// "Choose an image…": the picked image becomes every song's only cover.
final class NewCover extends CoverDraft {
  const NewCover(this.image);

  final FilePicture image;

  @override
  bool operator ==(Object other) => other is NewCover && other.image == image;

  @override
  int get hashCode => image.hashCode;
}

/// "Remove the cover": every picture leaves the files; the default cover shows.
final class RemovedCover extends CoverDraft {
  const RemovedCover();

  @override
  bool operator ==(Object other) => other is RemovedCover;

  @override
  int get hashCode => 0;
}

/// What the user changed in the editor and has not saved yet (design `ed.draft`).
@immutable
class TagDraft {
  const TagDraft({
    this.texts = const {},
    this.names = const {},
    this.joined = const {},
    this.beforeSplit = const {},
    this.splitEach = const {},
    this.cover,
  });

  /// Text typed into a field. A field without an entry keeps each song's own value.
  final Map<TagField, String> texts;

  /// Artist or genre names the user split one value into (the chip field).
  final Map<TagField, List<String>> names;

  /// Artist or genre fields whose several names the user joined into one ("Join into one name").
  /// Their text is in [texts].
  final Set<TagField> joined;

  /// The typed text of the fields in [names] before the split, and whether it was in [joined]:
  /// "Join into one name" shows it again.
  final Map<TagField, ({String text, bool isJoined})> beforeSplit;

  /// Artist or genre fields whose "Split each one" is on (several songs).
  final Set<TagField> splitEach;

  /// The Cover section's choice; null keeps each song's cover.
  final CoverDraft? cover;

  bool get isEmpty =>
      texts.isEmpty && names.isEmpty && joined.isEmpty && splitEach.isEmpty && cover == null;

  TagDraft _copy({
    Map<TagField, String>? texts,
    Map<TagField, List<String>>? names,
    Set<TagField>? joined,
    Map<TagField, ({String text, bool isJoined})>? beforeSplit,
    Set<TagField>? splitEach,
    CoverDraft? Function()? cover,
  }) => TagDraft(
    texts: Map.unmodifiable(texts ?? this.texts),
    names: Map.unmodifiable(names ?? this.names),
    joined: Set.unmodifiable(joined ?? this.joined),
    beforeSplit: Map.unmodifiable(beforeSplit ?? this.beforeSplit),
    splitEach: Set.unmodifiable(splitEach ?? this.splitEach),
    cover: cover != null ? cover() : this.cover,
  );

  /// The Cover section's radio: a new image, removed, or null to keep each song's cover.
  TagDraft withCover(CoverDraft? cover) => _copy(cover: () => cover);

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
  TagDraft withSplit(TagField field, List<String> splitNames) {
    final typed = texts[field];
    return _copy(
      names: {...names, field: List.unmodifiable(splitNames)},
      texts: {...texts}..remove(field),
      joined: {...joined}..remove(field),
      // Other names than those of the typed text have no text to go back to.
      beforeSplit: typed == null
          ? ({...beforeSplit}..remove(field))
          : {...beforeSplit, field: (text: typed, isJoined: joined.contains(field))},
    );
  }

  /// "Join into one name": the text that the user typed and split shows again. Without one,
  /// [fileHasNames] says whether the file itself holds several names: then they become one, else
  /// the split the user made is dropped.
  TagDraft withJoined(TagField field, List<String> shownNames, {required bool fileHasNames}) {
    final before = beforeSplit[field];
    final text = before?.text ?? (fileHasNames ? shownNames.join(tagValueJoiner) : null);
    return _copy(
      names: {...names}..remove(field),
      beforeSplit: {...beforeSplit}..remove(field),
      texts: text == null ? null : {...texts, field: text},
      joined: (before?.isJoined ?? fileHasNames) ? {...joined, field} : null,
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
      _equality.equals(other.beforeSplit, beforeSplit) &&
      _equality.equals(other.splitEach, splitEach) &&
      other.cover == cover;

  @override
  int get hashCode =>
      Object.hash(_equality.hash([texts, names, joined, beforeSplit, splitEach]), cover);
}
