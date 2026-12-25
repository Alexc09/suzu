import 'chord_quality.dart';
import 'chord_timeline.dart';
import 'known_progressions.dart';

/// One chord of the song as a step of the scale, with its time in the song.
class SongStep {
  const SongStep(
    this.step, {
    required this.start,
    required this.end,
    required this.length,
    required this.beats,
  });

  final ProgressionStep step;
  final Duration start;
  final Duration end;

  /// Without a short hole inside it.
  final Duration length;

  /// [length] in beats.
  final double beats;
}

const int _minorThird = 3;
const int _majorThird = 4;
const int _perfectFifth = 7;

/// From a minor key up to the major key with the same notes: A minor to C major.
const int _relativeMajor = 3;

/// The note that is 1 for the finder. The key finder often mixes up a major key and its relative minor;
/// counted like this, the names stay the same. (`SongStepNumbers` has the numbers on the screen.) Null:
/// the key is not known.
int? firstNoteOf(ChordTimeline timeline) => switch (timeline.key.root) {
  final root? => pitchClass(root + (timeline.key.isMinor ? _relativeMajor : 0)),
  null => null,
};

/// The song's chords as steps, cut where there is no chord. The same chord again, with another bass or
/// a 7th, is one step, and so is a chord shorter than [shortestChordBeats] with the one before it.
/// Empty when the key is not known.
List<List<SongStep>> songStepsOf(ChordTimeline timeline, {required double shortestChordBeats}) {
  final first = firstNoteOf(timeline);
  if (first == null) return const [];
  int semitonesOf(TimelineChord item) => pitchClass(item.chord.rootPitchClass! - first);
  final usualThirds = _usualThirds(timeline, semitonesOf);

  final parts = <List<SongStep>>[[]];
  for (final item in timeline.items) {
    final part = parts.last;
    final isShort = item.beats < shortestChordBeats;
    if (item.isNoChord) {
      if (!isShort && part.isNotEmpty) parts.add([]);
      continue;
    }
    final semitones = semitonesOf(item);
    final ProgressionStep step = (
      semitones: semitones,
      isMinor: _isMinor(item) ?? usualThirds[semitones] ?? isMinorInScale(semitones),
    );
    final length = item.chord.end - item.chord.start;
    if (part.isNotEmpty && (isShort || part.last.step == step)) {
      part.last = SongStep(
        part.last.step,
        start: part.last.start,
        end: item.chord.end,
        length: part.last.length + length,
        beats: part.last.beats + item.beats,
      );
    } else if (!isShort) {
      part.add(
        SongStep(
          step,
          start: item.chord.start,
          end: item.chord.end,
          length: length,
          beats: item.beats,
        ),
      );
    }
  }
  return [
    for (final part in parts)
      if (part.isNotEmpty) part,
  ];
}

/// The chord built from the scale's own notes is minor on 2, 3, 6 and 7.
bool isMinorInScale(int semitones) => const {2, 4, 9, 11}.contains(semitones);

/// How to write the chord on [step] in short: major, minor, or dim when the song plays it mostly
/// with a lowered fifth.
String plainQualityOf(ChordTimeline timeline, ProgressionStep step) {
  final first = firstNoteOf(timeline);
  if (!step.isMinor || first == null) return step.isMinor ? 'm' : '';
  var loweredLead = Duration.zero;
  for (final item in timeline.items) {
    if (item.isNoChord || _isMinor(item) != true) continue;
    if (pitchClass(item.chord.rootPitchClass! - first) != step.semitones) continue;
    final length = item.chord.end - item.chord.start;
    final notes = ChordQuality.of(item.chord.quality).pitchClasses;
    loweredLead += notes.contains(_perfectFifth) ? -length : length;
  }
  return loweredLead > Duration.zero ? 'dim' : 'm';
}

/// Null for a chord with neither third (sus, 5).
bool? _isMinor(TimelineChord item) {
  final notes = ChordQuality.of(item.chord.quality).pitchClasses;
  if (notes.contains(_majorThird)) return false;
  return notes.contains(_minorThird) ? true : null;
}

/// Whether the song plays each root mostly major or minor: what a sus chord on it stands for.
Map<int, bool> _usualThirds(ChordTimeline timeline, int Function(TimelineChord) semitonesOf) {
  final minorLead = <int, Duration>{};
  for (final item in timeline.items) {
    if (item.isNoChord) continue;
    final isMinor = _isMinor(item);
    if (isMinor == null) continue;
    final length = item.chord.end - item.chord.start;
    minorLead.update(
      semitonesOf(item),
      (lead) => isMinor ? lead + length : lead - length,
      ifAbsent: () => isMinor ? length : -length,
    );
  }
  return {for (final MapEntry(:key, :value) in minorLead.entries) key: value > Duration.zero};
}
