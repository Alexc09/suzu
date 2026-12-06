import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../../platform/tag_editor_service.dart';
import 'edited_song.dart';
import 'tag_draft.dart';
import 'tag_field.dart';
import 'tag_rules.dart';

/// What one song's file gets.
@immutable
class SongTagChange {
  const SongTagChange({required this.song, required this.newTags, this.newPictures});

  final EditedSong song;

  /// Only the tags that change; an empty list removes the tag.
  final Map<String, List<String>> newTags;

  /// The file's pictures after the save (empty removes the cover); null keeps them.
  final List<FilePicture>? newPictures;
}

/// How a confirm-sheet line describes a change.
enum TagChangeKind {
  /// Set to one typed value.
  setTo,

  /// The tag is removed.
  removed,

  /// Split into the given names.
  splitInto,

  /// Several names joined back into one.
  joined,

  /// "Split each one": each song's own value is split.
  splitEach,

  /// The cover becomes the picked image.
  newCover,

  /// The cover is removed.
  coverRemoved,
}

/// One line of the confirm sheet: "Album · 12 songs  “New name”".
@immutable
class TagChangeLine {
  const TagChangeLine({
    this.field,
    required this.kind,
    required this.songCount,
    this.values = const [],
  });

  /// Null for the cover line.
  final TagField? field;
  final TagChangeKind kind;
  final int songCount;

  /// The typed value ([TagChangeKind.setTo], [TagChangeKind.joined]) or the names
  /// ([TagChangeKind.splitInto]).
  final List<String> values;

  @override
  bool operator ==(Object other) =>
      other is TagChangeLine &&
      other.field == field &&
      other.kind == kind &&
      other.songCount == songCount &&
      listEquals(other.values, values);

  @override
  int get hashCode => Object.hash(field, kind, songCount, Object.hashAll(values));

  @override
  String toString() => 'TagChangeLine($field, $kind, $songCount, $values)';
}

/// What Save would do: the files that change, how many already match, and the lines to show.
@immutable
class TagSavePlan {
  const TagSavePlan({required this.changes, required this.alreadyMatchCount, required this.lines});

  final List<SongTagChange> changes;
  final int alreadyMatchCount;
  final List<TagChangeLine> lines;
}

/// The values of one field on the songs being edited.
@immutable
class FieldSummary {
  const FieldSummary({required this.distinctTexts, required this.sameNames});

  /// Each different text, in song order ('' for a song without a value).
  final List<String> distinctTexts;

  /// The names when every song holds the same several names (artist, genre), else null.
  final List<String>? sameNames;

  bool get isSame => distinctTexts.length == 1;

  /// The shared text, or null when the songs differ.
  String? get sameText => isSame ? distinctTexts.single : null;
}

/// The editor's derived state for [songs] and a [draft] (design `summary`, `cur`, `newVal`,
/// `plan`, `changeLines`). Pure: no widgets, no time other than [now].
class TagEditLogic {
  TagEditLogic(this.songs, this.draft, {required this.now})
    : summaries = {for (final field in TagField.values) field: _summarise(songs, field)};

  final List<EditedSong> songs;
  final TagDraft draft;

  /// For the year check (next year is the latest accepted).
  final DateTime now;

  final Map<TagField, FieldSummary> summaries;

  bool get isManySongs => songs.length > 1;

  static FieldSummary _summarise(List<EditedSong> songs, TagField field) {
    final texts = <String>[];
    for (final song in songs) {
      final text = song.textOf(field);
      if (!texts.contains(text)) texts.add(text);
    }
    final names = songs.map((song) => song.namesOf(field)).toList();
    final first = names.firstOrNull;
    final isSameNames =
        first != null && names.every((other) => other != null && listEquals(other, first));
    return FieldSummary(distinctTexts: texts, sameNames: isSameNames ? first : null);
  }

  /// The text the field shows.
  String textOf(TagField field) => draft.texts[field] ?? summaries[field]!.sameText ?? '';

  /// True when the songs differ and the user has not typed one value for all.
  bool isKeptDifferent(TagField field) =>
      !draft.texts.containsKey(field) && !summaries[field]!.isSame;

  bool isChanged(TagField field) =>
      draft.texts.containsKey(field) || draft.names.containsKey(field);

  /// How many of the songs have lyrics in their file.
  int get lyricsSongCount =>
      songs.where((song) => song.textOf(TagField.lyrics).trim().isNotEmpty).length;

  /// How many of the songs have a cover in their file.
  int get coverSongCount => songs.where((song) => song.hasCover).length;

  /// The pictures Save writes into [song]'s file, or null when its cover stays.
  List<FilePicture>? _newPictures(EditedSong song) => switch (draft.cover) {
    null => null,
    NewCover(:final image) => [image],
    RemovedCover() => song.hasCover ? const [] : null,
  };

  /// The names the chip field shows, or null when the field shows as text.
  List<String>? shownNames(TagField field) {
    if (!field.canHoldSeveral) return null;
    final split = draft.names[field];
    if (split != null) return split;
    if (draft.texts.containsKey(field) || draft.joined.contains(field)) return null;
    return summaries[field]!.sameNames;
  }

  bool get hasYearError => !isAcceptedYear(draft.texts[TagField.year] ?? '', now);

  bool get hasTrackNumberError => !isAcceptedTrackNumber(draft.texts[TagField.trackNumber] ?? '');

  /// One song only: the title's video-site junk and the title without it.
  ({String junk, String cleanTitle})? get titleSuggestion =>
      isManySongs ? null : titleCleanup(textOf(TagField.title));

  List<String>? _split(TagField field, String value) =>
      field == TagField.artist ? splitArtistNames(value) : splitGenreNames(value);

  /// One song, or one value on all songs: the names the value seems to hold.
  List<String>? splitSuggestion(TagField field) {
    final summary = summaries[field]!;
    if (isManySongs && !summary.isSame) return null;
    if (draft.names.containsKey(field)) return null;
    final parts = _split(field, textOf(field));
    if (parts == null) return null;
    final isFileAlreadySplit = !draft.texts.containsKey(field) && summary.sameNames != null;
    return isFileAlreadySplit ? null : parts;
  }

  /// Several songs with different values: the songs whose one value seems to hold several
  /// names. Empty when the field was typed, or nothing would split.
  List<EditedSong> splitEachCandidates(TagField field) {
    if (!isManySongs || summaries[field]!.isSame || draft.texts.containsKey(field)) return const [];
    return [
      for (final song in songs)
        if (song.namesOf(field) == null && _split(field, song.textOf(field)) != null) song,
    ];
  }

  static List<String> _valuesFromText(String text) =>
      text.trim().isEmpty ? const [] : [text.trim()];

  /// The new values of [field] for [song], or null when the field stays as it is.
  List<String>? _newValues(EditedSong song, TagField field) {
    final split = draft.names[field];
    if (split != null) return split;
    if (draft.joined.contains(field)) {
      return _valuesFromText(draft.texts[field] ?? song.textOf(field));
    }
    final typed = draft.texts[field];
    if (typed != null) return _valuesFromText(typed);
    if (draft.splitEach.contains(field) && song.namesOf(field) == null) {
      return _split(field, song.textOf(field));
    }
    return null;
  }

  bool _differs(EditedSong song, TagField field, List<String> newValues) => field == TagField.year
      ? (newValues.firstOrNull ?? '') != song.textOf(field)
      : !listEquals(newValues, song.valuesOf(field));

  /// What Save would write. Empty when nothing would change.
  TagSavePlan plan() {
    final changes = <SongTagChange>[];
    for (final song in songs) {
      final newTags = <String, List<String>>{};
      for (final field in TagField.values) {
        final values = _newValues(song, field);
        if (values != null && _differs(song, field, values)) newTags[field.fileKey] = values;
      }
      final newPictures = _newPictures(song);
      if (newTags.isNotEmpty || newPictures != null) {
        changes.add(SongTagChange(song: song, newTags: newTags, newPictures: newPictures));
      }
    }
    return TagSavePlan(
      changes: changes,
      alreadyMatchCount: songs.length - changes.length,
      lines: _lines(changes),
    );
  }

  /// Save is on: something changes and every typed value is accepted.
  bool get canSave => !hasYearError && !hasTrackNumberError && plan().changes.isNotEmpty;

  List<TagChangeLine> _lines(List<SongTagChange> changes) {
    int countOf(TagField field) =>
        changes.where((change) => change.newTags.containsKey(field.fileKey)).length;
    final nameLines = <TagChangeLine>[];
    final valueLines = <TagChangeLine>[];
    for (final field in TagField.values) {
      final count = countOf(field);
      if (count == 0) continue;
      final split = draft.names[field];
      final typed = draft.texts[field];
      if (split != null) {
        nameLines.add(
          TagChangeLine(
            field: field,
            kind: TagChangeKind.splitInto,
            songCount: count,
            values: split,
          ),
        );
      } else if (draft.joined.contains(field)) {
        nameLines.add(
          TagChangeLine(
            field: field,
            kind: TagChangeKind.joined,
            songCount: count,
            values: [typed ?? ''],
          ),
        );
      } else if (typed != null) {
        valueLines.add(
          TagChangeLine(
            field: field,
            kind: typed.trim().isEmpty ? TagChangeKind.removed : TagChangeKind.setTo,
            songCount: count,
            values: typed.trim().isEmpty ? const [] : [typed.trim()],
          ),
        );
      } else {
        nameLines.add(TagChangeLine(field: field, kind: TagChangeKind.splitEach, songCount: count));
      }
    }
    final coverCount = changes.where((change) => change.newPictures != null).length;
    if (coverCount > 0) {
      valueLines.add(
        TagChangeLine(
          kind: draft.cover is NewCover ? TagChangeKind.newCover : TagChangeKind.coverRemoved,
          songCount: coverCount,
        ),
      );
    }
    return [...nameLines, ...valueLines];
  }
}
