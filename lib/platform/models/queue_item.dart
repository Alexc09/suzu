import 'package:flutter/foundation.dart';

import 'song_record.dart';

/// MediaStore's content URI for audio, the base of every song URI the player opens.
const String mediaStoreAudioUriBase = 'content://media/external/audio/media';

/// One song in the player's queue.
@immutable
class QueueItem {
  const QueueItem({
    required this.songId,
    required this.mediaStoreId,
    required this.uri,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
  });

  /// Builds the queue item for a scanned song. [songId] is our database id.
  factory QueueItem.fromSong({required int songId, required SongRecord song}) =>
      QueueItem(
        songId: songId,
        mediaStoreId: song.mediaStoreId,
        uri: '$mediaStoreAudioUriBase/${song.mediaStoreId}',
        title: song.title,
        artist: song.artist,
        album: song.album,
        durationMs: song.durationMs,
      );

  /// Our database id.
  final int songId;
  final int mediaStoreId;

  /// content:// URI the player opens.
  final String uri;
  final String title;
  final String artist;
  final String album;
  final int durationMs;

  @override
  bool operator ==(Object other) =>
      other is QueueItem &&
      other.songId == songId &&
      other.mediaStoreId == mediaStoreId &&
      other.uri == uri &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.durationMs == durationMs;

  @override
  int get hashCode =>
      Object.hash(songId, mediaStoreId, uri, title, artist, album, durationMs);

  @override
  String toString() => 'QueueItem($songId, $title)';
}
