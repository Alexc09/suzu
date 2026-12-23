import 'dart:io';
import 'dart:math';

import 'package:music_player/data/chords/chord_timeline.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/progression_finder.dart';
import 'package:music_player/data/chords/progression_steps.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/platform/models.dart';

const _roots = {
  'C': 0,
  'D♭': 1,
  'D': 2,
  'E♭': 3,
  'E': 4,
  'F': 5,
  'G': 7,
  'A♭': 8,
  'A': 9,
  'B♭': 10,
  'B': 11,
};
const Duration testBeat = Duration(milliseconds: 500);

/// Made-up rows: "Am" is 4 beats, "Am:2" two; "-" is no chord.
ChordTimeline timelineOf(String chords, {int? key = 0, bool isMinor = false}) {
  final rows = <SongChord>[];
  var at = Duration.zero;
  for (final text in chords.trim().split(RegExp(r'\s+'))) {
    final [name, ...beats] = text.split(':');
    final end = at + testBeat * (beats.isEmpty ? 4 : double.parse(beats.single));
    final root = RegExp('^[A-G]♭?').stringMatch(name);
    rows.add(
      SongChord(
        start: at,
        end: end,
        rootPitchClass: root == null ? null : _roots[root],
        quality: root == null ? '' : name.substring(root.length),
      ),
    );
    at = end;
  }
  final song = SongChords(
    model: ChordModel.fast,
    keyPitchClass: key,
    isMinorKey: isMinor,
    beats: [for (var time = Duration.zero; time < at; time += testBeat) time],
    chords: rows,
  );
  return ChordTimeline.of(song, at)!;
}

List<KnownProgression> get _known =>
    KnownProgressions.parse(File(KnownProgressions.assetPath).readAsStringSync()).progressions;

List<FoundProgression> findIn(ChordTimeline timeline) =>
    findProgressions(timeline, known: _known, tuning: const ChordProgressionTuning());

bool isOutsideKey(ChordTimeline timeline) => progressionsOutsideKey(
  timeline,
  known: _known,
  tuning: const ChordProgressionTuning(),
).isNotEmpty;

/// The chords of [known] in C major, once through, a bar of 4 beats for each unit of its `bars`.
String songOf(KnownProgression known) => [
  for (final (index, step) in known.steps.indexed)
    '${_roots.keys.firstWhere((name) => _roots[name] == step.semitones)}'
        '${step.isMinor ?? isMinorInScale(step.semitones) ? 'm' : ''}:${4 * (known.bars?[index] ?? 1)}',
].join(' ');

String times(int count, String chords) => List.filled(count, chords).join(' ');

/// One to three parts, each some rounds of a loop with a few chords of another round after it. Half of the
/// loops are from [known], so that they meet each other and loops that are in no list.
String madeUpSong(Random random, List<KnownProgression> known) {
  const chords = ['C', 'Dm', 'Em', 'E', 'F', 'G', 'Am', 'B♭'];
  String part() {
    final loop = random.nextBool()
        ? songOf(known[random.nextInt(known.length)])
        : [
            for (var i = 3 + random.nextInt(3); i > 0; i--) chords[random.nextInt(chords.length)],
          ].join(' ');
    final broken = loop.split(' ')..removeAt(0);
    return '${times(2 + random.nextInt(4), loop)} ${broken.join(' ')}';
  }

  return [for (var i = 1 + random.nextInt(3); i > 0; i--) part()].join(' ');
}

extension FinderNumbers on FoundProgression {
  /// "1-6-2-5" as the finder counts: on the major scale, a minor key from its relative major.
  String get numbers => steps.map((step) => stepNumber(step.semitones)).join('-');
}
