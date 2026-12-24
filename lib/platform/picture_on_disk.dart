import 'dart:io';
import 'dart:typed_data';

import 'tag_editor_service.dart';

/// A [FilePicture] whose bytes stay in a file until they are asked for, and are read again each
/// time, so that a song with many big pictures is never in memory as a whole.
class PictureOnDisk implements FilePicture {
  const PictureOnDisk({
    required this._path,
    required this._sizeBytes,
    required this.mimeType,
    required this.pictureType,
    required this.description,
  });

  final String _path;
  final int _sizeBytes;

  @override
  final String mimeType;
  @override
  final String pictureType;
  @override
  final String description;

  /// Throws [PicturesUnreadableException] when the file is gone (Android may empty the cache) or
  /// not whole.
  @override
  Uint8List get bytes {
    final Uint8List read;
    try {
      read = File(_path).readAsBytesSync();
    } on FileSystemException catch (error) {
      throw PicturesUnreadableException('$error');
    }
    if (read.length != _sizeBytes) {
      throw PicturesUnreadableException('${read.length} bytes instead of $_sizeBytes');
    }
    return read;
  }

  @override
  FilePicture inMemory() => FilePicture(
    bytes: bytes,
    mimeType: mimeType,
    pictureType: pictureType,
    description: description,
  );
}
