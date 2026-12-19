import 'package:flutter/foundation.dart';

/// Whether [songId] is a file that another app opened with this one, and not a library song. The
/// playback service gives those ids below zero; the database counts up from 1.
bool isOpenedFile(int songId) => songId < 0;

/// A file that another app opened with this one. Texts are empty and numbers 0 when not known.
@immutable
class OpenedFile {
  const OpenedFile({
    required this.songId,
    this.canOpen = true,
    this.mediaStoreId,
    this.fileName = '',
    this.sizeBytes = 0,
    this.title = '',
    this.artist = '',
    this.album = '',
    this.durationMs = 0,
  });

  /// Below zero ([isOpenedFile]).
  final int songId;

  /// False: the file is gone, or the app may not read it.
  final bool canOpen;

  /// When the file's address is one of MediaStore's.
  final int? mediaStoreId;
  final String fileName;
  final int sizeBytes;
  final String title;
  final String artist;
  final String album;
  final int durationMs;

  /// The title in its tags, else the file name without its ending.
  String get shownTitle {
    if (title.isNotEmpty) return title;
    final dot = fileName.lastIndexOf('.');
    return dot > 0 ? fileName.substring(0, dot) : fileName;
  }
}
