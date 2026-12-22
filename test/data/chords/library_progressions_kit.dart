import 'dart:io';

import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/song_chords_codec.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/platform/models.dart';

import 'progression_test_kit.dart';

/// Every known progression, from the app's own file.
final List<KnownProgression> realKnownProgressions = KnownProgressions.parse(
  File(KnownProgressions.assetPath).readAsStringSync(),
).progressions;

/// Saves the made-up [chords] ("C G Am F", see [timelineOf]) of a song; empty: no chords detected.
Future<void> seedChords(
  AppDatabase db,
  int songId,
  String chords, {
  ChordModel model = ChordModel.fast,
  int modelVersion = 1,
  int songDurationMs = 200000,
}) => db.chordQueries.save(
  SongChordResultsCompanion.insert(
    songId: songId,
    model: model,
    modelVersion: modelVersion,
    songDurationMs: songDurationMs,
    chordsJson: chordsJsonOf(chords, model: model),
    analysedAt: DateTime(2026),
  ),
);

String chordsJsonOf(String chords, {ChordModel model = ChordModel.fast}) {
  if (chords.isEmpty) {
    return songChordsToJsonText(
      SongChords(
        model: model,
        keyPitchClass: null,
        isMinorKey: false,
        beats: const [],
        chords: const [],
      ),
    );
  }
  final timeline = timelineOf(chords);
  final end = timeline.items.last.chord.end;
  return songChordsToJsonText(
    SongChords(
      model: model,
      keyPitchClass: timeline.key.root,
      isMinorKey: timeline.key.isMinor,
      beats: [for (var time = Duration.zero; time < end; time += testBeat) time],
      chords: [for (final item in timeline.items) item.chord],
    ),
  );
}
