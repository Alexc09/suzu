import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

import '../../data/tag_edit/song_tag_row.dart';
import '../../platform/tag_editor_service.dart';
import 'tag_field.dart';

/// One song in the editor, with the tags read from its file.
@immutable
class EditedSong {
  const EditedSong({
    required this.songId,
    required this.mediaStoreId,
    required this.listTitle,
    required this.path,
    required this.relativePath,
    required this.fileName,
    required this.fileTags,
    this.readProblem,
    this.pictureCount = 0,
    this.disc = 0,
  });

  final int songId;
  final int mediaStoreId;

  /// The title the song lists show (the database's), for the head and the result sheet.
  final String listTitle;

  /// The file's full path, kept in the tag backup.
  final String path;

  /// The song's folder from the storage root, e.g. `Music/Pop/`.
  final String relativePath;
  final String fileName;

  /// The editable tags as read from the file. When the file could not be read, the database's
  /// values stand in (decision 2026-12-06), and saving reports [readProblem] for this song.
  final Map<String, List<String>> fileTags;

  /// Why the file can't be read or changed; null when it can.
  final TagFileProblem? readProblem;

  /// How many pictures (covers) the file holds.
  final int pictureCount;

  /// The disc of the song's album, from the database (0: none). The editor doesn't change it.
  final int disc;

  bool get hasCover => pictureCount > 0;

  /// Where the file is, as the result sheet shows it.
  String get filePath => '$relativePath$fileName';

  List<String> valuesOf(TagField field) => fileTags[field.fileKey] ?? const [];

  /// The field's text: values joined with ", "; the year is the first 4 digits of DATE; lyrics
  /// with "\n" line ends (files often use "\r").
  String textOf(TagField field) => switch (field) {
    TagField.year => yearOfDate(valuesOf(field).firstOrNull) ?? '',
    TagField.lyrics => valuesOf(field).join('\n').replaceAll('\r\n', '\n').replaceAll('\r', '\n'),
    _ => valuesOf(field).join(tagValueJoiner),
  };

  /// The names of an artist or genre tag that holds several, else null.
  List<String>? namesOf(TagField field) {
    final values = valuesOf(field);
    return field.canHoldSeveral && values.length > 1 ? values : null;
  }

  @override
  bool operator ==(Object other) =>
      other is EditedSong &&
      other.songId == songId &&
      other.mediaStoreId == mediaStoreId &&
      other.readProblem == readProblem &&
      other.pictureCount == pictureCount &&
      other.disc == disc &&
      const DeepCollectionEquality().equals(other.fileTags, fileTags);

  @override
  int get hashCode => Object.hash(songId, mediaStoreId, readProblem);
}
