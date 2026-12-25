import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import '../../platform/models.dart' show ChordModel;
import '../config/tuning.dart';
import 'chord_timeline.dart';
import 'known_progressions.dart';
import 'own_progression.dart' show isOwnProgressionId;
import 'progression_finder.dart';
import 'song_chords_codec.dart';

/// The known progressions of every song with chords.
@immutable
class LibraryProgressions {
  const LibraryProgressions({
    required this.namesBySongId,
    this.waitingSongIds = const {},
    this.ownIds = const {},
  });

  static const LibraryProgressions none = LibraryProgressions(namesBySongId: {});

  /// The ids (`KnownProgression.name`) of each song on the phone whose chords were worked through; empty
  /// for a song that repeats none of the known progressions. A song of [waitingSongIds] keeps those it had
  /// before the known progressions changed, so that no list is empty until the new ones are there.
  final Map<int, Set<String>> namesBySongId;

  /// Songs with chords whose names are not worked out yet, or only before the known progressions changed.
  /// Without names in [namesBySongId] nobody knows whether they have one or not, so neither "is" nor
  /// "is not" may match them.
  final Set<int> waitingSongIds;

  /// The ids of the user's own progressions.
  final Set<String> ownIds;

  /// The user deleted it, but a rule or filter still holds it.
  bool isDeleted(String id) => isOwnProgressionId(id) && !ownIds.contains(id);

  /// False: a song may have it, but nobody knows yet, so a count of 0 would be wrong.
  bool isCounted(String id) =>
      !isDeleted(id) &&
      (waitingSongIds.isEmpty || namesBySongId.values.any((names) => names.contains(id)));

  bool hasChords(int songId) =>
      namesBySongId.containsKey(songId) || waitingSongIds.contains(songId);

  int get songsWithChordsCount =>
      namesBySongId.length + waitingSongIds.where((id) => !namesBySongId.containsKey(id)).length;

  /// How many songs of the whole library have each name.
  Map<String, int> get songCountsByName {
    final counts = <String, int>{};
    for (final name in namesBySongId.values.expand((names) => names)) {
      counts[name] = (counts[name] ?? 0) + 1;
    }
    return counts;
  }

  /// The songs that [songCountsByName] counts for [id].
  List<int> songIdsWith(String id) => [
    for (final MapEntry(key: songId, value: names) in namesBySongId.entries)
      if (names.contains(id)) songId,
  ];

  static const _hash = DeepCollectionEquality();

  @override
  bool operator ==(Object other) =>
      other is LibraryProgressions &&
      _hasNames(other.namesBySongId) &&
      setEquals(other.waitingSongIds, waitingSongIds) &&
      setEquals(other.ownIds, ownIds);

  /// Songs share their sets, also with those of the last read, so few are looked through.
  bool _hasNames(Map<int, Set<String>> other) =>
      other.length == namesBySongId.length &&
      other.entries.every((entry) => setEquals(entry.value, namesBySongId[entry.key]));

  @override
  int get hashCode => Object.hash(
    _hash.hash(namesBySongId),
    Object.hashAllUnordered(waitingSongIds),
    Object.hashAllUnordered(ownIds),
  );
}

/// Songs on the phone whose shown chords have the same progressions.
typedef SongsWithProgressions = ({
  List<int> songIds,

  /// Those of older rules when they are not ready. Null: not worked out yet, no chords were detected, or
  /// they can't be worked through.
  Set<String>? names,

  /// Their progressions are worked out with today's rules.
  bool isReady,
});

/// Which progressions the songs have, without the songs. [ids] may hold own ones that the user deleted
/// since.
typedef DetectedProgressions = ({Set<String> ids, bool hasWaitingSongs});

LibraryProgressions libraryProgressionsOf(
  Iterable<SongsWithProgressions> groups, {
  Set<String> ownIds = const {},
}) {
  final namesBySongId = <int, Set<String>>{};
  final waitingSongIds = <int>{};
  for (final (:songIds, :names, :isReady) in groups) {
    if (!isReady) waitingSongIds.addAll(songIds);
    if (names == null) continue;
    final hasDeleted =
        !isReady && names.any((id) => isOwnProgressionId(id) && !ownIds.contains(id));
    final shownNames = hasDeleted
        ? {
            for (final id in names)
              if (!isOwnProgressionId(id) || ownIds.contains(id)) id,
          }
        : names;
    for (final songId in songIds) {
      namesBySongId[songId] = shownNames;
    }
  }
  return LibraryProgressions(
    ownIds: ownIds,
    namesBySongId: namesBySongId,
    waitingSongIds: waitingSongIds,
  );
}

/// Changes with everything that decides a song's names: the finder, the known progressions and the
/// numbers in tuning.json. (The words on screen are not part of it: only their ids are stored.)
String progressionRulesKey(List<KnownProgression> known, ChordProgressionTuning tuning) {
  final rules = jsonEncode([
    progressionFinderVersion,
    [
      tuning.minShare,
      tuning.minSecondShare,
      tuning.minShareTogether,
      tuning.shortestChordBeats,
      tuning.phraseMinRounds,
      tuning.phraseMinShare,
      tuning.longPhraseMinShare,
    ],
    for (final progression in known)
      [
        progression.name,
        progression.hasUsualName,
        for (final step in progression.steps) [step.semitones, step.isMinor],
        progression.isChain,
        progression.bars,
      ],
  ]);
  return sha1.convert(utf8.encode(rules)).toString();
}

/// Saved chords as the database has them.
typedef SavedChordsText = ({int songId, ChordModel model, int songDurationMs, String chordsJson});

/// The ids of the known progressions in [saved]; null when it holds no chords.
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
    for (final found in findProgressions(timeline, known: known, tuning: tuning)) ...found.ids,
  };
}
