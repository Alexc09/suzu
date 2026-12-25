import 'chord_quality.dart';
import 'chord_timeline.dart';
import 'known_progressions.dart';
import 'progression_key.dart';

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

const int _perfectFifth = 7;

/// The note that is 1 for the finder. The key finder often mixes up a major key and its relative minor;
/// counted like this, the names stay the same. (`SongStepNumbers` has the numbers on the screen.) Null:
/// the key is not known.
int? firstNoteOf(ChordTimeline timeline) => firstNoteOfKey(timeline.key);

/// [betterKeyMove] for the chords of [timeline].
int keyMoveOf(ChordTimeline timeline) => betterKeyMove(timeline.key, [
  for (final item in timeline.items)
    if (!item.isNoChord)
      (
        root: item.chord.rootPitchClass!,
        isMinor: item.isMinor,
        length: item.chord.end - item.chord.start,
      ),
]);

/// The song's chords as steps, cut where there is no chord. The same chord again, with another bass or
/// a 7th, is one step, and so is a chord shorter than [shortestChordBeats] with the one before it.
/// Empty when the key is not known. [keyMove]: counted from a first note this much higher.
List<List<SongStep>> songStepsOf(
  ChordTimeline timeline, {
  required double shortestChordBeats,
  int keyMove = 0,
}) {
  final first = firstNoteOf(timeline);
  if (first == null) return const [];
  int semitonesOf(TimelineChord item) => pitchClass(item.chord.rootPitchClass! - first - keyMove);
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
      isMinor: item.isMinor ?? usualThirds[semitones] ?? isMinorInScale(semitones),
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

/// How to write the chord on [step] in short: major, minor, or dim when the song plays it mostly
/// with a lowered fifth.
String plainQualityOf(ChordTimeline timeline, ProgressionStep step) {
  final first = firstNoteOf(timeline);
  if (!step.isMinor || first == null) return step.isMinor ? 'm' : '';
  var loweredLead = Duration.zero;
  for (final item in timeline.items) {
    if (item.isNoChord || item.isMinor != true) continue;
    if (pitchClass(item.chord.rootPitchClass! - first) != step.semitones) continue;
    final length = item.chord.end - item.chord.start;
    final notes = ChordQuality.of(item.chord.quality).pitchClasses;
    loweredLead += notes.contains(_perfectFifth) ? -length : length;
  }
  return loweredLead > Duration.zero ? 'dim' : 'm';
}

/// Whether the song plays each root mostly major or minor: what a sus chord on it stands for.
Map<int, bool> _usualThirds(ChordTimeline timeline, int Function(TimelineChord) semitonesOf) {
  final minorLead = <int, Duration>{};
  for (final item in timeline.items) {
    if (item.isNoChord) continue;
    final isMinor = item.isMinor;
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
