import 'dart:convert';

import 'package:path/path.dart' as p;

import 'm3u8_builder.dart';

/// Names of the files inside a zip, safe to unpack on Android, Windows, macOS and Linux. Pure.

const String zipExtension = '.zip';

/// `Long drive.m3u8` → `Long drive.zip`.
String zipNameFor(String playlistFileName) =>
    '${p.withoutExtension(playlistFileName)}$zipExtension';

/// Folder marks, characters Windows refuses, and control characters.
final RegExp _forbidden = RegExp(r'[\\/:*?"<>|\x00-\x1f\x7f]');
final RegExp _spaces = RegExp(r'\s+');

/// Windows drops them when it unpacks, so two names could become one.
final RegExp _endDotsAndSpaces = RegExp(r'[. ]+$');

/// Names Windows keeps for devices, with any extension.
final RegExp _windowsDevice = RegExp(r'^(con|prn|aux|nul|com\d|lpt\d)(\.|$)', caseSensitive: false);

/// Linux, Android and SD cards take 255 bytes; the rest is for " (12)".
const int _maxNameBytes = 240;

/// A plain file name that can't lead out of its folder.
String safeNameInZip(String fileName, {required String fallbackName}) {
  final cleaned = fileName
      .replaceAll(_forbidden, ' ')
      .replaceAll(_spaces, ' ')
      .trim()
      .replaceAll(_endDotsAndSpaces, '');
  final extension = p.posix.extension(cleaned);
  var stem = cleaned
      .substring(0, cleaned.length - extension.length)
      .replaceAll(_endDotsAndSpaces, '');
  // Only an extension is left (".mp3" reads as a name without one).
  if (stem.isEmpty) return '$fallbackName$extension';
  if (extension.isEmpty && stem.startsWith('.') && !stem.substring(1).contains('.')) {
    return '$fallbackName$stem';
  }
  if (_windowsDevice.hasMatch(stem)) stem = '_$stem';
  final runes = stem.runes.toList();
  final room = _maxNameBytes - utf8.encode(extension).length;
  while (runes.length > 1 && utf8.encode(String.fromCharCodes(runes)).length > room) {
    runes.removeLast();
  }
  return '${String.fromCharCodes(runes).trimRight()}$extension';
}

/// One name per path, in order. A name that is taken gets " (2)", " (3)" …, also when only the
/// case differs. [taken] is the playlist file's name.
List<String> songNamesInZip(
  List<String> paths, {
  required String taken,
  required String fallbackName,
}) {
  final used = {taken.toLowerCase()};
  // Where to go on counting, so thousands of equal names stay quick.
  final next = <String, int>{};
  return [
    for (final path in paths)
      () {
        final name = safeNameInZip(p.posix.basename(path), fallbackName: fallbackName);
        final extension = p.posix.extension(name);
        final stem = name.substring(0, name.length - extension.length);
        var candidate = name;
        while (!used.add(candidate.toLowerCase())) {
          final number = next.update(name.toLowerCase(), (n) => n + 1, ifAbsent: () => 2);
          candidate = '$stem ($number)$extension';
        }
        return candidate;
      }(),
  ];
}

/// The playlist file for the zip: each song lies next to it. A name that starts with `#` would
/// read as a comment, so it gets `./`.
String buildM3u8InZip(List<ExportSong> songs, List<String> namesInZip) {
  final buffer = StringBuffer()..writeln(m3uHeader);
  for (final (index, song) in songs.indexed) {
    final name = namesInZip[index];
    buffer
      ..writeln(extinfLine(song))
      ..writeln(name.startsWith('#') ? './$name' : name);
  }
  return buffer.toString();
}
