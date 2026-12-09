import 'dart:convert';

import '../../platform/models.dart' show ChordModel, SongChord, SongChords;

/// [song] as the text saved in the database. Times are in milliseconds; a chord is
/// `[start, end, root, quality, bass]`, root null = no chord.
String songChordsToJsonText(SongChords song) => jsonEncode({
  'key': song.keyPitchClass,
  'minor': song.isMinorKey,
  'beats': [for (final beat in song.beats) beat.inMilliseconds],
  'chords': [
    for (final chord in song.chords)
      [
        chord.start.inMilliseconds,
        chord.end.inMilliseconds,
        chord.rootPitchClass,
        chord.quality,
        chord.bassPitchClass,
      ],
  ],
});

/// Null when [text] is damaged: the song then counts as not analysed, and can be analysed again.
SongChords? songChordsFromJsonText(String text, ChordModel model) {
  try {
    return songChordsFromJson(jsonDecode(text), model);
  } on FormatException {
    return null;
  }
}

/// The same from [songChordsToJsonText]'s decoded JSON.
SongChords? songChordsFromJson(Object? json, ChordModel model) {
  try {
    if (json case {
      'key': final int? key,
      'minor': final bool isMinor,
      'beats': final List<Object?> beats,
      'chords': final List<Object?> chords,
    }) {
      return SongChords(
        model: model,
        keyPitchClass: key,
        isMinorKey: isMinor,
        beats: [for (final beat in beats) Duration(milliseconds: beat! as int)],
        chords: [for (final chord in chords) _chordOf(chord! as List<Object?>)],
      );
    }
    return null;
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}

SongChord _chordOf(List<Object?> fields) {
  if (fields case [
    final int startMs,
    final int endMs,
    final int? root,
    final String quality,
    final int? bass,
  ]) {
    return SongChord(
      start: Duration(milliseconds: startMs),
      end: Duration(milliseconds: endMs),
      rootPitchClass: root,
      quality: quality,
      bassPitchClass: bass,
    );
  }
  throw FormatException('Not a saved chord', fields);
}
