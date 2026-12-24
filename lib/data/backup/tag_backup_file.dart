import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';

import '../../platform/tag_editor_service.dart' show FilePicture;

// The tag editor's backup of the old tags (docs/backup-format.md › Tag backups): a zip named
// `tags-YYYY-MM-DD-HHMM.zip` holding [tagBackupEntryName] and, when songs had covers, one
// `covers/N.ext` entry per different picture, written before any file changes.

const String tagBackupFormatId = 'dev.musicplayer.music_player-tags';

/// Bumped only when a reader of an older version would get it wrong; new optional keys don't.
const int tagBackupFormatVersion = 1;

/// The JSON entry inside a tag backup zip (next to the `covers/` entries).
const String tagBackupEntryName = 'tags.json';

/// The folder inside the zip that holds the pictures.
const String tagBackupCoversFolder = 'covers/';

/// One song's file and the editable tags it held before the edit.
@immutable
class TagBackupSong {
  const TagBackupSong({
    required this.mediaStoreId,
    required this.path,
    required this.tags,
    this.pictures = const [],
  });

  final int mediaStoreId;

  /// The file's full path when the backup was made.
  final String path;

  /// Tag name (TITLE, ARTIST, …) to every value the file held; a missing name had no value.
  final Map<String, List<String>> tags;

  /// Every picture the file held, in file order, byte for byte. Empty for a song without covers
  /// and for a backup made before covers were saved.
  final List<FilePicture> pictures;
}

@immutable
class TagBackup {
  const TagBackup({required this.createdAt, required this.songs});

  final DateTime createdAt;
  final List<TagBackupSong> songs;
}

Map<String, Object?> _backupToJson(DateTime createdAt, List<Map<String, Object?>> songs) => {
  'format': tagBackupFormatId,
  'version': tagBackupFormatVersion,
  'createdAt': createdAt.toUtc().toIso8601String(),
  'songs': songs,
};

/// [pictureNames]: the entry name in the zip of each of [song]'s pictures.
Map<String, Object?> _songToJson(TagBackupSong song, List<String> pictureNames) => {
  'mediaStoreId': song.mediaStoreId,
  'path': song.path,
  'tags': song.tags,
  if (pictureNames.isNotEmpty)
    'pictures': [
      for (final (index, picture) in song.pictures.indexed)
        {
          'file': pictureNames[index],
          'mimeType': picture.mimeType,
          'pictureType': picture.pictureType,
          'description': picture.description,
        },
    ],
};

/// Reads the JSON of a [TagBackupWriter]. Throws [FormatException] for anything else. A picture is
/// read with [readEntry] (the bytes of a zip entry, null when it is missing); without it, or
/// when the entry is missing, the picture is left out and the tags still load.
TagBackup tagBackupFromJson(Object? json, {Uint8List? Function(String name)? readEntry}) {
  if (json is! Map<String, Object?> || json['format'] != tagBackupFormatId) {
    throw const FormatException('not a tag backup');
  }
  final version = json['version'];
  if (version is! int || version > tagBackupFormatVersion) {
    throw FormatException('tag backup version $version is newer than $tagBackupFormatVersion');
  }
  final songs = json['songs'];
  if (songs is! List<Object?>) throw const FormatException('no songs list');
  return TagBackup(
    createdAt: DateTime.parse(json['createdAt']! as String),
    songs: [
      for (final song in songs.cast<Map<String, Object?>>())
        TagBackupSong(
          mediaStoreId: song['mediaStoreId']! as int,
          path: song['path']! as String,
          tags: {
            for (final MapEntry(:key, :value) in (song['tags']! as Map<String, Object?>).entries)
              key: (value! as List<Object?>).cast<String>().toList(),
          },
          pictures: [
            for (final picture
                in (song['pictures'] as List<Object?>? ?? const []).cast<Map<String, Object?>>())
              if (readEntry?.call(picture['file']! as String) case final bytes?)
                FilePicture(
                  bytes: bytes,
                  mimeType: picture['mimeType']! as String,
                  pictureType: picture['pictureType'] as String? ?? FilePicture.frontCover,
                  description: picture['description'] as String? ?? '',
                ),
          ],
        ),
    ],
  );
}

/// Writes a tag backup zip to a file song by song, so only one song's covers are in memory at a
/// time. Equal pictures (the songs of one album) are stored once.
class TagBackupWriter {
  /// Starts the zip at [path]. [digestOf] gives a picture's checksum, worked out in the background.
  TagBackupWriter(String path, {required this.createdAt, required this._digestOf})
    : _out = OutputFileStream(path) {
    _zip.startEncode(_out, modified: createdAt);
  }

  final DateTime createdAt;
  final Future<String> Function(Uint8List bytes) _digestOf;
  final OutputFileStream _out;
  final ZipEncoder _zip = ZipEncoder();
  final List<Map<String, Object?>> _songs = [];

  /// The entry name of each picture that is in the zip.
  final Map<({String digest, String mimeType}), String> _names = {};

  Future<void> add(TagBackupSong song) async {
    final names = <String>[];
    for (final picture in song.pictures) {
      // Once: each call may read the picture's file again.
      final bytes = picture.bytes;
      final key = (digest: await _digestOf(bytes), mimeType: picture.mimeType);
      var name = _names[key];
      if (name == null) {
        name = '$tagBackupCoversFolder${_names.length + 1}${_extensionOf(picture.mimeType)}';
        // Images are compressed already.
        _zip.add(ArchiveFile.noCompress(name, bytes.length, bytes));
        _names[key] = name;
      }
      names.add(name);
    }
    _songs.add(_songToJson(song, names));
  }

  /// Writes the tags and closes the file: only now is it a whole zip.
  void finish() {
    final json = utf8.encode(jsonEncode(_backupToJson(createdAt, _songs)));
    _zip
      ..add(ArchiveFile.bytes(tagBackupEntryName, json))
      ..endEncode();
    _out.closeSync();
  }

  /// Closes a file that will not be finished.
  void abandon() => _out.closeSync();
}

/// Reads a tag backup zip, covers included. Throws [FormatException] when it is not one.
TagBackup decodeTagBackupZip(Uint8List bytes) {
  final archive = ZipDecoder().decodeBytes(bytes);
  final entry = archive.findFile(tagBackupEntryName);
  if (entry == null) throw const FormatException('no $tagBackupEntryName in the zip');
  final json = jsonDecode(utf8.decode(entry.readBytes()!));
  return tagBackupFromJson(
    json,
    readEntry: (name) {
      final bytes = archive.findFile(name)?.readBytes();
      return bytes == null ? null : Uint8List.fromList(bytes);
    },
  );
}

String _extensionOf(String mimeType) => switch (mimeType) {
  'image/jpeg' => '.jpg',
  'image/png' => '.png',
  'image/webp' => '.webp',
  'image/gif' => '.gif',
  _ => '.img',
};

String _two(int value) => value.toString().padLeft(2, '0');

/// The first name for a tag backup made at [localTime] that is not in [takenNames]:
/// `tags-YYYY-MM-DD-HHMM.zip`, then `-2`, `-3` … so it never replaces another file.
String tagBackupFileName(DateTime localTime, {Set<String> takenNames = const {}}) {
  final t = localTime;
  final stem = 'tags-${t.year}-${_two(t.month)}-${_two(t.day)}-${_two(t.hour)}${_two(t.minute)}';
  var name = '$stem.zip';
  for (var copy = 2; takenNames.contains(name); copy++) {
    name = '$stem-$copy.zip';
  }
  return name;
}
