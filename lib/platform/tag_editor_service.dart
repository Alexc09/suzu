import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

/// The tag names the tag editor reads and writes (TagLib property names, the bridge contract in
/// docs/architecture.md › Tag editor).
abstract final class TagKeys {
  static const String title = 'TITLE';
  static const String artist = 'ARTIST';
  static const String album = 'ALBUM';
  static const String albumArtist = 'ALBUMARTIST';
  static const String genre = 'GENRE';
  static const String date = 'DATE';
  static const String trackNumber = 'TRACKNUMBER';

  /// Plain (unsynced) lyrics: ID3 USLT, MP4 `©lyr`, Vorbis/FLAC LYRICS.
  static const String lyrics = 'LYRICS';
}

/// One picture inside a song file (ID3 APIC, MP4 `covr`, FLAC/Ogg PICTURE), kept byte for byte.
@immutable
class FilePicture {
  const FilePicture({
    required this.bytes,
    required this.mimeType,
    this.pictureType = frontCover,
    this.description = '',
  });

  /// TagLib's name for the picture type players show as the cover.
  static const String frontCover = 'Front Cover';

  final Uint8List bytes;

  /// For example `image/jpeg` or `image/png`.
  final String mimeType;

  /// TagLib's picture type name, for example "Front Cover" or "Back Cover".
  final String pictureType;
  final String description;

  /// This picture with its bytes in memory: one from [TagEditorService.withPictures] may read
  /// them from a file that goes away.
  FilePicture inMemory() => this;

  @override
  bool operator ==(Object other) =>
      other is FilePicture &&
      other.mimeType == mimeType &&
      other.pictureType == pictureType &&
      other.description == description &&
      listEquals(other.bytes, bytes);

  @override
  int get hashCode => Object.hash(mimeType, pictureType, description, bytes.length);

  @override
  String toString() => 'FilePicture($mimeType, $pictureType, ${bytes.length} bytes)';
}

/// The pictures in a song's file can't be read. Never the same as a song without pictures.
class PicturesUnreadableException implements Exception {
  const PicturesUnreadableException(this.message);

  final String message;

  @override
  String toString() => 'PicturesUnreadableException: $message';
}

/// Why a song's file can't be read or changed. Each file is fully saved or left as it was.
enum TagFileProblem {
  /// Not MP3, M4A/MP4, FLAC, OGG/OGA or OPUS (for example WAV, WMA or raw AAC).
  unsupportedFileType,

  /// Android 10 and older: the app may only change files from Android 11 on.
  androidTooOld,

  /// The file's storage is not mounted or can't be written (for example a removed SD card).
  storageNotWritable,

  /// Less free space in the app's cache than twice the file's size.
  notEnoughSpace,

  /// The user did not allow the app to change the file.
  accessDenied,

  /// The media store has no such song, or the file is gone.
  fileNotFound,

  /// The file's tags could not be read.
  readFailed,

  /// Writing the new tags failed; the file was left as it was.
  writeFailed,

  /// The written copy did not read back as expected; the file was left as it was.
  verifyFailed,

  /// Writing failed and putting the old file back failed too; see [TagWriteResult].
  restoreFailed,

  /// The app closed during an earlier save of this song, and the song is not put back yet.
  brokenEarlier,
}

/// What a write did: no problem when the file was saved. `rescuedPath`, after
/// [TagFileProblem.restoreFailed]: where the old file is, such as `Music/Rescued songs/Song.mp3`;
/// null when the app keeps it and offers it again at its next start.
typedef TagWriteResult = ({TagFileProblem? problem, String? rescuedPath});

/// The editable tags of one song's file, as read from the file.
@immutable
class SongFileTags {
  const SongFileTags({
    required this.mediaStoreId,
    required this.tags,
    this.problem,
    this.pictureCount = 0,
  });

  final int mediaStoreId;

  /// [TagKeys] names to every value the file holds (several for multi-value artists or
  /// genres). A missing key means no value.
  final Map<String, List<String>> tags;

  /// Set when the file could not be read, or is known not to be changeable. [tags] is then
  /// empty.
  final TagFileProblem? problem;

  /// How many pictures (covers) the file holds.
  final int pictureCount;

  @override
  bool operator ==(Object other) =>
      other is SongFileTags &&
      other.mediaStoreId == mediaStoreId &&
      other.problem == problem &&
      other.pictureCount == pictureCount &&
      const DeepCollectionEquality().equals(other.tags, tags);

  @override
  int get hashCode =>
      Object.hash(mediaStoreId, problem, pictureCount, const DeepCollectionEquality().hash(tags));

  @override
  String toString() => 'SongFileTags($mediaStoreId, $tags, $problem, $pictureCount pictures)';
}

/// Reads and safely changes the tags inside song files (Kotlin `tageditor/`).
abstract interface class TagEditorService {
  /// The editable tags of each song, in the order given.
  Future<List<SongFileTags>> readTags(List<int> mediaStoreIds);

  /// Asks the user once to let the app change these files. Returns the ids the app may change
  /// (all, or none when the user said no or the phone is too old).
  Future<Set<int>> requestWriteAccess(List<int> mediaStoreIds);

  /// Writes [newTags] into one song's file through a checked copy. Only the given keys change;
  /// an empty list removes the tag. [pictures], when given, become the file's only pictures
  /// (empty removes every cover); null keeps the pictures.
  Future<TagWriteResult> writeTags(
    int mediaStoreId,
    Map<String, List<String>> newTags, {
    List<FilePicture>? pictures,
  });

  /// Whether covers can be read, picked and written (the editor shows its Cover section).
  bool get canEditCovers;

  /// Gives [use] every picture in one song's file, in file order; none when it has none. Their
  /// bytes are read one picture at a time, each time they are asked for, and only until [use]
  /// ends: keep a picture with [FilePicture.inMemory]. Throws [PicturesUnreadableException] when
  /// they can't be read, here or while [use] reads them.
  Future<T> withPictures<T>(int mediaStoreId, Future<T> Function(List<FilePicture> pictures) use);

  /// Shows Android's photo picker. The picked image as a front cover (JPEG or PNG, scaled down
  /// when large), or null when the user picked nothing.
  Future<FilePicture?> pickCoverImage();
}
