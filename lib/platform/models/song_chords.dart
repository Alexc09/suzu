import 'package:flutter/foundation.dart';

/// The two AI models that can work out a song's chords.
enum ChordModel { fast, detailed }

/// One chord as the analysis gives it. Pitch classes: 0 = C … 11 = B.
@immutable
class SongChord {
  const SongChord({
    required this.start,
    required this.end,
    required this.rootPitchClass,
    this.quality = '',
    this.bassPitchClass,
  });

  final Duration start;
  final Duration end;

  /// Null: no chord here.
  final int? rootPitchClass;

  /// The kind of chord in the analysis' own spelling: '' is major, `m7(9)` a minor 9.
  final String quality;

  /// The lowest note when it is not the root (C/E); null: the root.
  final int? bassPitchClass;

  @override
  bool operator ==(Object other) =>
      other is SongChord &&
      other.start == start &&
      other.end == end &&
      other.rootPitchClass == rootPitchClass &&
      other.quality == quality &&
      other.bassPitchClass == bassPitchClass;

  @override
  int get hashCode => Object.hash(start, end, rootPitchClass, quality, bassPitchClass);
}

/// A finished analysis of one song.
@immutable
class SongChords {
  const SongChords({
    required this.model,
    required this.chords,
    this.beats = const [],
    this.keyPitchClass,
    this.isMinorKey = false,
  });

  final ChordModel model;
  final List<SongChord> chords;

  /// When the beats of the song are; can be empty.
  final List<Duration> beats;

  /// The song's key, for sharps or flats. Null: unknown.
  final int? keyPitchClass;
  final bool isMinorKey;

  @override
  bool operator ==(Object other) =>
      other is SongChords &&
      other.model == model &&
      listEquals(other.chords, chords) &&
      listEquals(other.beats, beats) &&
      other.keyPitchClass == keyPitchClass &&
      other.isMinorKey == isMinorKey;

  @override
  int get hashCode =>
      Object.hash(model, Object.hashAll(chords), Object.hashAll(beats), keyPitchClass, isMinorKey);
}
