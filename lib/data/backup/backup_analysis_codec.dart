import 'dart:convert';
import 'dart:typed_data';

import '../database/app_database.dart';
import '../logic/embedding_codec.dart';
import 'backup_analysis.dart';
import 'backup_codec.dart';

/// `analysis.json` and `embeddings.bin` (docs/backup-format.md › AI results): the [BackupAnalysis]
/// as two files, and back.

/// The version of these two files this app writes and reads. Results of a newer one are left out.
const int backupAnalysisVersion = 1;

/// The two files' bytes.
typedef EncodedBackupAnalysis = ({Uint8List json, Uint8List embeddings});

/// Songs whose results hold a broken value (NaN, infinite, an embedding of another size) are left
/// out, and so are the songs after [maxBytes] is reached, because a restore would refuse the file.
/// Null when no song is left.
EncodedBackupAnalysis? encodeBackupAnalysis(BackupAnalysis analysis, {required int maxBytes}) {
  // Written song by song: one string of the whole file would be held in memory twice.
  final json = BytesBuilder(copy: false)
    ..add(
      utf8.encode(
        '{"version":$backupAnalysisVersion,"model":${jsonEncode(embeddingModel)},"songs":[',
      ),
    );
  final end = utf8.encode(']}');
  final embeddings = BytesBuilder(copy: false);
  for (final song in analysis.songs) {
    if (!_hasOnlyFiniteValues(song.result)) continue;
    final entry = utf8.encode(
      '${embeddings.isEmpty ? '' : ','}${jsonEncode(_songToJson(song))}',
    );
    final size = json.length + entry.length + end.length + embeddings.length + embeddingBytes;
    if (size > maxBytes) break;
    json.add(entry);
    embeddings.add(song.result.embedding);
  }
  if (embeddings.isEmpty) return null;
  json.add(end);
  return (json: json.takeBytes(), embeddings: embeddings.takeBytes());
}

/// Reads `analysis.json`; [readEmbeddings] gives `embeddings.bin`, if it has the given size. A
/// broken song is skipped. Null for results of another model or a newer version, and when no song
/// is left. Throws [FormatException] for files that are damaged as a whole.
BackupAnalysis? decodeBackupAnalysis(
  Uint8List json, {
  required Uint8List Function(int expectedBytes) readEmbeddings,
}) {
  final decoded = jsonDecode(utf8.decode(json));
  if (decoded is! Map<String, Object?>) throw const FormatException('analysis.json: not an object');
  final version = decoded['version'];
  if (version is! int) throw const FormatException('analysis.json: no version');
  if (version > backupAnalysisVersion || decoded['model'] != embeddingModel) return null;
  final entries = decoded['songs'];
  if (entries is! List) throw const FormatException('analysis.json: no songs');
  final embeddings = readEmbeddings(entries.length * embeddingBytes);
  final songs = [
    for (final (place, entry) in entries.indexed)
      // A copy of its own, so one song's result does not keep the whole file in memory.
      ?_songFromJson(
        entry,
        embeddings.sublist(place * embeddingBytes, (place + 1) * embeddingBytes),
      ),
  ];
  return songs.isEmpty ? null : BackupAnalysis(songs);
}

bool _hasOnlyFiniteValues(SongAnalysisRow row) =>
    row.embedding.length == embeddingBytes &&
    decodeEmbedding(row.embedding).every((value) => value.isFinite) &&
    [
      row.style1Score,
      row.style2Score,
      row.style3Score,
      row.voiceProbability,
      row.languageProbability,
      row.bpm,
      row.bpmConfidence,
      row.keyStrength,
      row.loudnessLufs,
      row.danceability,
      row.moodHappy,
      row.moodSad,
      row.moodRelaxed,
      row.moodAggressive,
      row.soundParty,
      row.soundAcoustic,
      row.soundElectronic,
    ].every((value) => value == null || value.isFinite);

/// Each column of `song_analysis` under its own name, but the song id and the embedding.
Map<String, Object?> _songToJson(BackupSongAnalysis song) {
  final row = song.result;
  return {
    'song': backupSongKeyToJson(song.song),
    'source': row.source.name,
    'style1': ?row.style1,
    'style1Score': ?row.style1Score,
    'style2': ?row.style2,
    'style2Score': ?row.style2Score,
    'style3': ?row.style3,
    'style3Score': ?row.style3Score,
    'hasVocals': row.hasVocals,
    'voiceProbability': row.voiceProbability,
    'languageCode': ?row.languageCode,
    'languageProbability': ?row.languageProbability,
    'languageVersion': row.languageVersion,
    'bpm': ?row.bpm,
    'bpmConfidence': ?row.bpmConfidence,
    'musicalKey': ?row.musicalKey,
    'keyStrength': ?row.keyStrength,
    'tempoKeyVersion': row.tempoKeyVersion,
    'loudnessLufs': ?row.loudnessLufs,
    'loudnessVersion': row.loudnessVersion,
    'danceability': row.danceability,
    'moodHappy': row.moodHappy,
    'moodSad': row.moodSad,
    'moodRelaxed': row.moodRelaxed,
    'moodAggressive': row.moodAggressive,
    'soundParty': ?row.soundParty,
    'soundAcoustic': ?row.soundAcoustic,
    'soundElectronic': ?row.soundElectronic,
    'instrumentScoresJson': ?row.instrumentScoresJson,
    'analysedAt': row.analysedAt.toUtc().toIso8601String(),
  };
}

/// Null for a broken entry, or one with a source this version does not know.
BackupSongAnalysis? _songFromJson(Object? entry, Uint8List embedding) {
  if (entry is! Map<String, Object?>) return null;
  try {
    final result = SongAnalysisRow(
      songId: 0,
      source: AnalysisSource.values.byName(_value<String>(entry, 'source')),
      style1: _value(entry, 'style1'),
      style1Score: _optionalNumber(entry, 'style1Score'),
      style2: _value(entry, 'style2'),
      style2Score: _optionalNumber(entry, 'style2Score'),
      style3: _value(entry, 'style3'),
      style3Score: _optionalNumber(entry, 'style3Score'),
      hasVocals: _value(entry, 'hasVocals'),
      voiceProbability: _number(entry, 'voiceProbability'),
      languageCode: _value(entry, 'languageCode'),
      languageProbability: _optionalNumber(entry, 'languageProbability'),
      languageVersion: _value(entry, 'languageVersion'),
      bpm: _optionalNumber(entry, 'bpm'),
      bpmConfidence: _optionalNumber(entry, 'bpmConfidence'),
      musicalKey: _value(entry, 'musicalKey'),
      keyStrength: _optionalNumber(entry, 'keyStrength'),
      tempoKeyVersion: _value(entry, 'tempoKeyVersion'),
      loudnessLufs: _optionalNumber(entry, 'loudnessLufs'),
      loudnessVersion: _value(entry, 'loudnessVersion'),
      danceability: _number(entry, 'danceability'),
      moodHappy: _number(entry, 'moodHappy'),
      moodSad: _number(entry, 'moodSad'),
      moodRelaxed: _number(entry, 'moodRelaxed'),
      moodAggressive: _number(entry, 'moodAggressive'),
      soundParty: _optionalNumber(entry, 'soundParty'),
      soundAcoustic: _optionalNumber(entry, 'soundAcoustic'),
      soundElectronic: _optionalNumber(entry, 'soundElectronic'),
      instrumentScoresJson: _value(entry, 'instrumentScoresJson'),
      embedding: embedding,
      analysedAt: DateTime.parse(_value(entry, 'analysedAt')),
    );
    if (!_hasOnlyFiniteValues(result)) return null;
    return BackupSongAnalysis(
      song: backupSongKeyFromJson(_value<Map<String, Object?>>(entry, 'song')),
      result: result,
    );
  } on Exception {
    return null; // This song is analysed again; the others still come back.
  } on ArgumentError {
    return null; // An unknown source.
  }
}

T _value<T>(Map<String, Object?> entry, String key) {
  final value = entry[key];
  return value is T ? value : throw FormatException('bad $key');
}

double _number(Map<String, Object?> entry, String key) => _value<num>(entry, key).toDouble();

double? _optionalNumber(Map<String, Object?> entry, String key) =>
    _value<num?>(entry, key)?.toDouble();
