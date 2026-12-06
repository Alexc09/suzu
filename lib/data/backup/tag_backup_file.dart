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

/// [pictureFileNames] gives each picture its entry name in the zip; a picture without a name is
/// left out of the JSON.
Map<String, Object?> tagBackupToJson(
  TagBackup backup, {
  Map<FilePicture, String> pictureFileNames = const {},
}) => {
  'format': tagBackupFormatId,
  'version': tagBackupFormatVersion,
  'createdAt': backup.createdAt.toUtc().toIso8601String(),
  'songs': [
    for (final song in backup.songs)
      {
        'mediaStoreId': song.mediaStoreId,
        'path': song.path,
        'tags': {for (final MapEntry(:key, :value) in song.tags.entries) key: value},
        if (song.pictures.any(pictureFileNames.containsKey))
          'pictures': [
            for (final picture in song.pictures)
              if (pictureFileNames[picture] case final file?)
                {
                  'file': file,
                  'mimeType': picture.mimeType,
                  'pictureType': picture.pictureType,
                  'description': picture.description,
                },
          ],
      },
  ],
};

/// Reads [tagBackupToJson]'s output. Throws [FormatException] for anything else. A picture is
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

/// The zip file's bytes. Pure and synchronous: call it in the background. Equal pictures (the
/// songs of one album) are stored once.
Uint8List encodeTagBackupZip(TagBackup backup) {
  final names = <FilePicture, String>{};
  final archive = Archive();
  for (final picture in backup.songs.expand((song) => song.pictures)) {
    if (names.containsKey(picture)) continue;
    final name = '$tagBackupCoversFolder${names.length + 1}${_extensionOf(picture.mimeType)}';
    names[picture] = name;
    archive.add(ArchiveFile.bytes(name, picture.bytes));
  }
  final json = utf8.encode(jsonEncode(tagBackupToJson(backup, pictureFileNames: names)));
  archive.addFile(ArchiveFile.bytes(tagBackupEntryName, json));
  return ZipEncoder().encodeBytes(archive, modified: backup.createdAt);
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
