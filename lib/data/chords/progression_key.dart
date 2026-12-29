import 'chord_names.dart';
import 'chord_quality.dart';
import 'known_progressions.dart';

/// From a minor key up to the major key with the same notes: A minor to C major.
const int _relativeMajor = 3;

/// The key finder's usual mistake: the key a fifth too high or too low, in semitones to the right one.
const List<int> _aFifthOff = [5, 7];

/// Another key counts only when this much more of the song's time fits it. A song that borrows a few
/// chords keeps its key.
const double _clearlyBetter = 0.1;

/// The first note of the major scale with the notes of [key]. Null: the key is not known.
int? firstNoteOfKey(ChordKey key) => switch (key.root) {
  final root? => pitchClass(root + (key.isMinor ? _relativeMajor : 0)),
  null => null,
};

/// From [key], the one found with the chords, to the key a fifth away that the [chords] fit clearly
/// better, in semitones; 0 when none does.
int betterKeyMove(ChordKey key, Iterable<({int root, bool? isMinor, Duration length})> chords) {
  final first = firstNoteOfKey(key);
  final all = chords.fold(Duration.zero, (sum, chord) => sum + chord.length);
  if (first == null || all == Duration.zero) return 0;
  double fitOf(int move) {
    final fitting = chords
        .where((chord) => fitsKey(pitchClass(chord.root - first - move), chord.isMinor))
        .fold(Duration.zero, (sum, chord) => sum + chord.length);
    return fitting.inMicroseconds / all.inMicroseconds;
  }

  final best = _aFifthOff.reduce((a, b) => fitOf(b) > fitOf(a) ? b : a);
  return fitOf(best) >= fitOf(0) + _clearlyBetter ? best : 0;
}

/// 3 is major too: it leads to 6, the first note of the minor key. A chord without a third fits by its
/// root alone.
bool fitsKey(int semitones, bool? isMinor) =>
    majorScale.contains(semitones) &&
    (isMinor == null || isMinor == isMinorInScale(semitones) || semitones == 4);
