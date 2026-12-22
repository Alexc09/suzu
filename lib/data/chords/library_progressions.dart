import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../platform/models.dart' show ChordModel;
import '../config/tuning.dart';
import 'chord_timeline.dart';
import 'known_progressions.dart';
import 'progression_finder.dart';
import 'song_chords_codec.dart';

/// The named progressions of every song with chords.
@immutable
class LibraryProgressions {
  const LibraryProgressions({required this.namesBySongId, this.waitingSongCount = 0});

  static const LibraryProgressions none = LibraryProgressions(namesBySongId: {});

  /// The names' ids (`chordProgressionName`) of each song on the phone that has chords; empty for a
  /// song that repeats none with a name. A song missing here has no chords.
  final Map<int, Set<String>> namesBySongId;

  /// Songs whose progressions are not worked out yet. They have no names so far.
  final int waitingSongCount;

  int get songsWithChordsCount => namesBySongId.length;
}

/// One saved chord result of a song on the phone, that the app can show.
typedef SavedProgressions = ({
  int songId,
  ChordModel model,

  /// The user's pick for the song; null: it follows the setting.
  ChordModel? pick,

  /// Its progressions are worked out with today's rules.
  bool isReady,

  /// Null: not worked out yet, or no chords were detected.
  Set<String>? names,
});

/// The progressions of the chords each song shows: of its own pick, else of [setting], else of the
/// other model (as `SongChordChoice.shown`).
LibraryProgressions libraryProgressionsOf(
  Iterable<SavedProgressions> saved, {
  required ChordModel setting,
}) {
  final shown = <int, SavedProgressions>{};
  for (final result in saved) {
    if (!shown.containsKey(result.songId) || result.model == (result.pick ?? setting)) {
      shown[result.songId] = result;
    }
  }
  return LibraryProgressions(
    namesBySongId: {
      for (final result in shown.values)
        if (!result.isReady || result.names != null) result.songId: result.names ?? const {},
    },
    waitingSongCount: shown.values.where((result) => !result.isReady).length,
  );
}

/// Changes with everything that decides a song's names: the finder, the known progressions and the
/// numbers in tuning.json. (The words on screen are not part of it: only their ids are stored.)
String progressionRulesKey(List<KnownProgression> known, ChordProgressionTuning tuning) {
  final rules = jsonEncode([
    progressionFinderVersion,
    [tuning.minShare, tuning.minSecondShare, tuning.minShareTogether, tuning.shortestChordBeats],
    for (final progression in known)
      [
        progression.name,
        for (final step in progression.steps) [step.semitones, step.isMinor],
        progression.isChain,
        progression.bars,
      ],
  ]);
  return sha1.convert(utf8.encode(rules)).toString();
}

/// Saved chords as the database has them.
typedef SavedChordsText = ({int songId, ChordModel model, int songDurationMs, String chordsJson});

/// The ids of the named progressions in [saved]; null when it holds no chords.
Set<String>? progressionNamesOf(
  SavedChordsText saved, {
  required List<KnownProgression> known,
  required ChordProgressionTuning tuning,
}) {
  final chords = songChordsFromJsonText(saved.chordsJson, saved.model);
  final timeline = chords == null
      ? null
      : ChordTimeline.of(chords, Duration(milliseconds: saved.songDurationMs));
  if (timeline == null) return null;
  return {
    for (final found in findProgressions(timeline, known: known, tuning: tuning)) ?found.name,
  };
}
