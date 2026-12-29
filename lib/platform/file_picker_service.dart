import 'dart:typed_data';

/// Android's file picker, and the file the user picked with it.
abstract interface class FilePickerService {
  /// Null when the user backs out without picking. With [extensions], Android greys out other files;
  /// without, every file can be picked. Throws when Android's picker fails.
  Future<PickedFile?> pick({List<String>? extensions});
}

abstract interface class PickedFile {
  /// As Android shows it.
  String get name;

  /// Its content address, for Android's side of the app. The access ends with the app's process.
  String get address;

  /// The path of a copy in the app's cache, which the caller deletes. Never copies more than
  /// [maxBytes]. Throws [PickedFileTooBigException] for a bigger file and
  /// [PickedFileUnreadableException] when it can't be read: moved, no access, no connection, or the
  /// phone's storage is full.
  Future<String> copy({required int maxBytes});

  /// All its bytes, for small files. Throws as [copy] does, and leaves no copy behind.
  Future<Uint8List> read({required int maxBytes});
}

class PickedFileTooBigException implements Exception {
  const PickedFileTooBigException(this.fileName);

  final String fileName;

  @override
  String toString() => 'PickedFileTooBigException';
}

class PickedFileUnreadableException implements Exception {
  const PickedFileUnreadableException(this.fileName, this.cause);

  final String fileName;
  final Object cause;

  @override
  String toString() => 'PickedFileUnreadableException: $cause';
}
