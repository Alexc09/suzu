import 'package:flutter/foundation.dart';

/// A text file to save or share; the text is written as UTF-8.
@immutable
class TextFile {
  const TextFile({required this.fileName, required this.utf8Text});

  /// e.g. `K-Pop mix.m3u8`. Characters Android does not allow in file names
  /// (`"*/:<>?\|` and control characters) are written as `_`.
  final String fileName;
  final String utf8Text;

  @override
  bool operator ==(Object other) =>
      other is TextFile &&
      other.fileName == fileName &&
      other.utf8Text == utf8Text;

  @override
  int get hashCode => Object.hash(fileName, utf8Text);

  @override
  String toString() => 'TextFile($fileName, ${utf8Text.length} chars)';
}

/// What [SystemService.saveTextFiles] wrote.
@immutable
class SaveTextFilesResult {
  const SaveTextFilesResult({required this.savedFileNames});

  /// The names the files were written under, in the order they were given.
  final List<String> savedFileNames;

  @override
  bool operator ==(Object other) =>
      other is SaveTextFilesResult &&
      listEquals(other.savedFileNames, savedFileNames);

  @override
  int get hashCode => Object.hashAll(savedFileNames);

  @override
  String toString() => 'SaveTextFilesResult($savedFileNames)';
}
