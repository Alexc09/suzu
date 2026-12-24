import 'dart:convert';
import 'dart:typed_data';

import '../../platform/models.dart' show ChordModel, SongChord, SongChords;
import '../chords/chord_quality.dart';
import '../chords/chords_repository.dart' show chordModelVersions;
import '../chords/song_chords_codec.dart';
import '../database/app_database.dart';
import 'backup_chords.dart';
import 'backup_codec.dart';

/// `chords.json` (docs/backup-format.md › Chords): the [BackupChords] as a file, and back.

/// The version of this file the app writes and reads. The chords of a newer one are left out.
const int backupChordsVersion = 1;

/// No song is longer. A time after this is a damaged value.
const int _longestTimeMs = Duration.millisecondsPerDay;

/// What `chords.json` starts with. The songs follow, and then [backupSongListEnd].
final Uint8List backupChordsJsonStart = utf8.encode('{"version":$backupChordsVersion,"songs":[');

/// The bytes a step of songs adds to `chords.json`. [isFull]: no later song may be added.
typedef EncodedChordsStep = ({Uint8List json, bool isFull});

/// The next [songs] of the file, which holds [jsonLength] bytes by now (at first
/// [backupChordsJsonStart]). Damaged results are left out, and so are the songs after [maxBytes] is
/// reached, because a restore would refuse the file.
EncodedChordsStep encodeChordsStep(
  List<BackupSongChords> songs, {
  required int jsonLength,
  required int maxBytes,
}) {
  final json = BytesBuilder(copy: false);
  for (final song in songs) {
    final results = [for (final row in song.results) ?_resultToJsonText(row)];
    if (results.isEmpty) continue;
    final isFirst = jsonLength + json.length == backupChordsJsonStart.length;
    final entry = utf8.encode(
      '${isFirst ? '' : ','}{"song":${jsonEncode(backupSongKeyToJson(song.song))},'
      '"results":[${results.join(',')}]}',
    );
    if (jsonLength + json.length + entry.length + backupSongListEnd.length > maxBytes) {
      return (json: json.takeBytes(), isFull: true);
    }
    json.add(entry);
  }
  return (json: json.takeBytes(), isFull: false);
}

/// Null when the saved chords are damaged: their text goes into the file as it is.
String? _resultToJsonText(SongChordsRow row) {
  if (songChordsFromJsonText(row.chordsJson, row.model) == null) return null;
  final about = jsonEncode({
    'model': row.model.name,
    'modelVersion': row.modelVersion,
    'songDurationMs': row.songDurationMs,
    'analysedAt': row.analysedAt.toUtc().toIso8601String(),
  });
  return '${about.substring(0, about.length - 1)},"chords":${row.chordsJson}}';
}

/// Reads `chords.json`. A broken result is skipped, and so is one of another version of its model.
/// Null for a newer version of the file, and when no song is left. Throws [FormatException] for a
/// file that is damaged as a whole.
BackupChords? decodeBackupChords(Uint8List json) {
  final decoded = utf8.decoder.fuse(const JsonDecoder()).convert(json);
  if (decoded is! Map<String, Object?>) throw const FormatException('chords.json: not an object');
  final version = decoded['version'];
  if (version is! int) throw const FormatException('chords.json: no version');
  if (version > backupChordsVersion) return null;
  final entries = decoded['songs'];
  if (entries is! List) throw const FormatException('chords.json: no songs');
  final songs = [for (final entry in entries) ?_songFromJson(entry)];
  return songs.isEmpty ? null : BackupChords(songs);
}

BackupSongChords? _songFromJson(Object? entry) {
  if (entry case {
    'song': final Map<String, Object?> song,
    'results': final List<Object?> results,
  }) {
    final byModel = <ChordModel, SongChordsRow>{};
    for (final result in results) {
      if (_resultFromJson(result) case final row?) byModel.putIfAbsent(row.model, () => row);
    }
    if (byModel.isEmpty) return null;
    try {
      return BackupSongChords(song: backupSongKeyFromJson(song), results: byModel.values.toList());
    } on Exception {
      return null; // This song is analysed again when asked for; the others still come back.
    }
  }
  return null;
}

SongChordsRow? _resultFromJson(Object? result) {
  if (result case {
    'model': final String modelName,
    'modelVersion': final int modelVersion,
    'songDurationMs': final int songDurationMs,
    'analysedAt': final String analysedAtText,
    'chords': final Map<String, Object?> saved,
  }) {
    final model = ChordModel.values.where((model) => model.name == modelName).firstOrNull;
    final analysedAt = DateTime.tryParse(analysedAtText);
    if (model == null || analysedAt == null || modelVersion != chordModelVersions[model]) {
      return null;
    }
    final chords = songChordsFromJson(saved, model);
    if (chords == null || !_isPossible(chords, songDurationMs)) return null;
    return SongChordsRow(
      songId: 0,
      model: model,
      modelVersion: modelVersion,
      songDurationMs: songDurationMs,
      chordsJson: songChordsToJsonText(chords),
      analysedAt: analysedAt,
    );
  }
  return null;
}

/// Whether an analysis can have given these chords for a song of this length. A file whose length
/// Android reads wrong has chords after its end, so those alone are no mistake.
bool _isPossible(SongChords song, int songDurationMs) =>
    songDurationMs > 0 &&
    _isNoteOrNull(song.keyPitchClass) &&
    song.beats.every(_isPossibleTime) &&
    song.chords.every(_isPossibleChord) &&
    (song.chords.isEmpty ||
        song.chords.any((chord) => chord.start.inMilliseconds < songDurationMs));

bool _isPossibleChord(SongChord chord) =>
    _isPossibleTime(chord.start) &&
    _isPossibleTime(chord.end) &&
    chord.start <= chord.end &&
    _isNoteOrNull(chord.rootPitchClass) &&
    _isNoteOrNull(chord.bassPitchClass) &&
    ChordQuality.isKnown(chord.quality);

bool _isPossibleTime(Duration time) => !time.isNegative && time.inMilliseconds <= _longestTimeMs;

bool _isNoteOrNull(int? note) => note == null || (note >= 0 && note < semitonesInOctave);
