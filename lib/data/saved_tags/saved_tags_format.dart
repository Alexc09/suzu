import 'dart:convert';
import 'dart:typed_data';

import '../logic/embedding_codec.dart';

/// Reads the saved-tags file (spec: `docs/saved-tags-format.md`).
abstract final class SavedTagsFormat {
  /// Value of the top-level `format` key.
  static const String formatName = 'music-player-saved-tags';

  /// The newest `version` this app reads. Files only grow by optional keys
  /// within a version; a higher version means a change this app can't read.
  static const int newestVersion = 1;

  /// The only embedding encoding version 1 knows.
  static const String embeddingEncoding = 'base64-float32-le';
}

/// The whole file is unreadable (not JSON, wrong format, newer version).
class SavedTagsFormatException implements Exception {
  const SavedTagsFormatException(this.message);
  final String message;

  @override
  String toString() => 'SavedTagsFormatException: $message';
}

class StyleGuess {
  const StyleGuess(this.label, this.score);
  final String label;
  final double score;
}

/// One song's saved tags.
class SavedSongTags {
  const SavedSongTags({
    required this.relativePath,
    required this.fileName,
    required this.styles,
    required this.hasVocals,
    required this.voiceProbability,
    required this.languageCode,
    required this.languageProbability,
    required this.bpm,
    required this.bpmConfidence,
    required this.musicalKey,
    required this.keyStrength,
    required this.danceability,
    required this.moodHappy,
    required this.moodSad,
    required this.moodRelaxed,
    required this.moodAggressive,
    required this.embeddingBytes,
    this.party,
    this.acoustic,
    this.electronic,
    this.instrumentScores,
  });

  /// Folder relative to the tagged music folder, `/`-separated, ending in
  /// `/`; empty for the top level.
  final String relativePath;
  final String fileName;
  final List<StyleGuess> styles;
  final bool hasVocals;
  final double voiceProbability;
  final String? languageCode;
  final double? languageProbability;
  final double? bpm;
  final double? bpmConfidence;
  final String? musicalKey;
  final double? keyStrength;
  final double danceability;
  final double moodHappy;
  final double moodSad;
  final double moodRelaxed;
  final double moodAggressive;

  /// Little-endian float32, as stored in the database.
  final Uint8List embeddingBytes;

  /// Sound scores (0–1); null when the file has none (older files).
  final double? party;
  final double? acoustic;
  final double? electronic;

  /// The Jamendo instrument scores by label (`piano` → 0.971); null when the
  /// file has none.
  final Map<String, double>? instrumentScores;
}

class ParsedSavedTags {
  const ParsedSavedTags(this.songs, this.invalidSongReasons);
  final List<SavedSongTags> songs;

  /// One line per song entry that was skipped, with the reason.
  final List<String> invalidSongReasons;
}

/// Parses a saved-tags file. Throws [SavedTagsFormatException] when the file
/// as a whole can't be read; bad song entries are skipped and listed.
ParsedSavedTags parseSavedTags(String jsonText) {
  final Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException catch (e) {
    throw SavedTagsFormatException('The file is not JSON: ${e.message}');
  }
  if (decoded is! Map<String, Object?>) {
    throw const SavedTagsFormatException('The file is not a JSON object.');
  }
  if (decoded['format'] != SavedTagsFormat.formatName) {
    throw const SavedTagsFormatException(
      'This is not a saved-tags file (format key is missing or different).',
    );
  }
  final version = decoded['version'];
  if (version is! int || version < 1) {
    throw const SavedTagsFormatException('The version key is missing.');
  }
  if (version > SavedTagsFormat.newestVersion) {
    throw SavedTagsFormatException(
      'The file is version $version; this app '
      'reads up to version ${SavedTagsFormat.newestVersion}.',
    );
  }
  final embeddingSize = _embeddingSize(decoded['embedding']);
  final songs = decoded['songs'];
  if (songs is! List) {
    throw const SavedTagsFormatException('The songs list is missing.');
  }

  final parsed = <SavedSongTags>[];
  final invalid = <String>[];
  for (var i = 0; i < songs.length; i++) {
    try {
      parsed.add(_parseSong(songs[i], embeddingSize));
    } on FormatException catch (e) {
      invalid.add('song ${i + 1}: ${e.message}');
    }
  }
  return ParsedSavedTags(parsed, invalid);
}

int _embeddingSize(Object? embedding) {
  if (embedding is! Map<String, Object?>) {
    throw const SavedTagsFormatException('The embedding key is missing.');
  }
  if (embedding['encoding'] != SavedTagsFormat.embeddingEncoding) {
    throw SavedTagsFormatException(
      'Unknown embedding encoding "${embedding['encoding']}".',
    );
  }
  final size = embedding['size'];
  if (size != embeddingSize) {
    throw SavedTagsFormatException(
      'Embeddings have $size values; this app needs $embeddingSize.',
    );
  }
  return embeddingSize;
}

SavedSongTags _parseSong(Object? song, int embeddingSize) {
  if (song is! Map<String, Object?>) {
    throw const FormatException('not an object');
  }
  final s = _Fields(song);
  final vocals = s.object('vocals');
  final language = s.optionalObject('language');
  final bpm = s.optionalObject('bpm');
  final key = s.optionalObject('key');
  final moods = s.object('moods');
  final bytes = _embeddingBytes(s.text('embedding'), embeddingSize);
  return SavedSongTags(
    relativePath: s.text('relativePath', allowEmpty: true),
    fileName: s.text('fileName'),
    styles: [for (final guess in s.list('styles')) _styleGuess(guess)],
    hasVocals: vocals.boolean('hasVocals'),
    voiceProbability: vocals.number('probability'),
    languageCode: language?.text('code'),
    languageProbability: language?.number('probability'),
    bpm: bpm?.number('value'),
    bpmConfidence: bpm?.number('confidence'),
    musicalKey: key?.text('value'),
    keyStrength: key?.number('strength'),
    danceability: s.number('danceability'),
    moodHappy: moods.number('happy'),
    moodSad: moods.number('sad'),
    moodRelaxed: moods.number('relaxed'),
    moodAggressive: moods.number('aggressive'),
    embeddingBytes: bytes,
    party: s.optionalNumber('party'),
    acoustic: s.optionalNumber('acoustic'),
    electronic: s.optionalNumber('electronic'),
    instrumentScores: s.optionalObject('instruments')?.numbers(),
  );
}

StyleGuess _styleGuess(Object? guess) {
  if (guess is! Map<String, Object?>) {
    throw const FormatException('a style guess is not an object');
  }
  final g = _Fields(guess);
  return StyleGuess(g.text('label'), g.number('score'));
}

Uint8List _embeddingBytes(String base64Text, int embeddingSize) {
  final Uint8List bytes;
  try {
    bytes = base64Decode(base64Text);
  } on FormatException {
    throw const FormatException('embedding is not base64');
  }
  final expectedBytes = embeddingSize * Float32List.bytesPerElement;
  if (bytes.length != expectedBytes) {
    throw FormatException(
      'embedding has ${bytes.length} bytes, expected $expectedBytes',
    );
  }
  return bytes;
}

/// Typed access to one JSON object; throws [FormatException] naming the key.
class _Fields {
  const _Fields(this._map);
  final Map<String, Object?> _map;

  String text(String key, {bool allowEmpty = false}) {
    final value = _map[key];
    if (value is String && (allowEmpty || value.isNotEmpty)) return value;
    throw FormatException('"$key" is missing or not text');
  }

  double number(String key) {
    final value = _map[key];
    if (value is num && value.isFinite) return value.toDouble();
    throw FormatException('"$key" is missing or not a number');
  }

  /// Null when the key is missing or null; a non-number is an error.
  double? optionalNumber(String key) => _map[key] == null ? null : number(key);

  /// Every value as a number, by key (for example the instrument scores).
  Map<String, double> numbers() => {
    for (final key in _map.keys) key: number(key),
  };

  bool boolean(String key) {
    final value = _map[key];
    if (value is bool) return value;
    throw FormatException('"$key" is missing or not true/false');
  }

  List<Object?> list(String key) {
    final value = _map[key];
    if (value is List) return value;
    throw FormatException('"$key" is missing or not a list');
  }

  _Fields object(String key) {
    final value = _map[key];
    if (value is Map<String, Object?>) return _Fields(value);
    throw FormatException('"$key" is missing or not an object');
  }

  /// Null when the key is missing or null (for example no language).
  _Fields? optionalObject(String key) => _map[key] == null ? null : object(key);
}
