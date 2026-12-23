import 'package:drift/drift.dart';

import '../../platform/tag_editor_service.dart';
import '../database/app_database.dart';
import '../logic/track_number.dart';

/// How several values of one tag show in a song row and in a text field ("A, B").
const String tagValueJoiner = ', ';

/// A 4-digit year at the start of a DATE value ("2016", "2016-05-01").
final RegExp _yearAtStart = RegExp(r'^\s*(\d{4})');

/// The leading digits of a TRACKNUMBER value ("3", "3/12").
final RegExp _trackAtStart = RegExp(r'^\s*(\d+)');

/// The year in a DATE value, or null when it does not start with 4 digits.
String? yearOfDate(String? date) => _yearAtStart.firstMatch(date ?? '')?.group(1);

/// The song row columns a tag edit changes (title, artist, album, album artist, genre, year and
/// track number), from the file's editable [tags] after the edit. A song without a title shows
/// its file name without the extension, as the media store does. [disc] is the disc of the song's row
/// (0: none): the editor does not read or change that tag.
SongsCompanion songRowFromFileTags(
  Map<String, List<String>> tags, {
  required String fileName,
  int disc = 0,
}) {
  String joined(String key) => (tags[key] ?? const []).join(tagValueJoiner);
  final title = joined(TagKeys.title);
  final genre = joined(TagKeys.genre);
  final year = yearOfDate(tags[TagKeys.date]?.firstOrNull);
  final track = int.tryParse(
    _trackAtStart.firstMatch(tags[TagKeys.trackNumber]?.firstOrNull ?? '')?.group(1) ?? '',
  );
  return SongsCompanion(
    title: Value(title.isNotEmpty ? title : _withoutExtension(fileName)),
    artist: Value(joined(TagKeys.artist)),
    album: Value(joined(TagKeys.album)),
    albumArtist: Value(joined(TagKeys.albumArtist)),
    genre: Value(genre.isEmpty ? null : genre),
    year: Value(year == null ? null : int.parse(year)),
    trackNumber: Value(trackNumberOf(disc: disc, track: track)),
  );
}

String _withoutExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  return dot > 0 ? fileName.substring(0, dot) : fileName;
}

/// The editable tags a song row knows, standing in for a file that could not be read.
Map<String, List<String>> fileTagsFromSongRow(Song song) {
  List<String> one(String? value) => value == null || value.isEmpty ? const [] : [value];
  return {
    TagKeys.title: one(song.title),
    TagKeys.artist: one(song.artist),
    TagKeys.album: one(song.album),
    TagKeys.albumArtist: one(song.albumArtist),
    TagKeys.genre: one(song.genre),
    TagKeys.date: one(song.year?.toString()),
    TagKeys.trackNumber: one(trackOnDisc(song.trackNumber)?.toString()),
  }..removeWhere((_, values) => values.isEmpty);
}
