import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';

// The tag editor's backup of the old tags (docs/backup-format.md › Tag backups): a zip named
// `tags-YYYY-MM-DD-HHMM.zip` holding [tagBackupEntryName], written before any file changes.

const String tagBackupFormatId = 'dev.musicplayer.music_player-tags';

/// Bumped only when a reader of an older version would get it wrong; new optional keys don't.
const int tagBackupFormatVersion = 1;

/// The one file inside a tag backup zip.
const String tagBackupEntryName = 'tags.json';

/// One song's file and the editable tags it held before the edit.
@immutable
class TagBackupSong {
  const TagBackupSong({required this.mediaStoreId, required this.path, required this.tags});

  final int mediaStoreId;

  /// The file's full path when the backup was made.
  final String path;

  /// Tag name (TITLE, ARTIST, …) to every value the file held; a missing name had no value.
  final Map<String, List<String>> tags;
}

@immutable
class TagBackup {
  const TagBackup({required this.createdAt, required this.songs});

  final DateTime createdAt;
  final List<TagBackupSong> songs;
}

Map<String, Object?> tagBackupToJson(TagBackup backup) => {
  'format': tagBackupFormatId,
  'version': tagBackupFormatVersion,
  'createdAt': backup.createdAt.toUtc().toIso8601String(),
  'songs': [
    for (final song in backup.songs)
      {
        'mediaStoreId': song.mediaStoreId,
        'path': song.path,
        'tags': {for (final MapEntry(:key, :value) in song.tags.entries) key: value},
      },
  ],
};

/// Reads [tagBackupToJson]'s output. Throws [FormatException] for anything else.
TagBackup tagBackupFromJson(Object? json) {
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
        ),
    ],
  );
}

/// The zip file's bytes. Pure and synchronous: call it in the background.
Uint8List encodeTagBackupZip(TagBackup backup) {
  final json = utf8.encode(jsonEncode(tagBackupToJson(backup)));
  final archive = Archive()..add(ArchiveFile.bytes(tagBackupEntryName, json));
  return ZipEncoder().encodeBytes(archive, modified: backup.createdAt);
}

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
