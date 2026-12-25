import 'chord_names.dart';
import 'chord_quality.dart';
import 'chord_timeline.dart';
import 'known_progressions.dart';
import 'progression_finder.dart';
import 'progression_steps.dart';

/// How the steps of one song's progressions are written on the screen: counted from the first note of
/// the key that the app shows for the song. The finder counts a minor key from its relative major, and
/// so do lists that belong to no song.
class SongStepNumbers {
  const SongStepNumbers._({
    required this.firstNote,
    required this._semitonesAbove,
    required this._isMinor,
  });

  /// [songKey]: the key shown for the song; null: it has none, and the key found with the chords counts.
  /// Null without any key.
  static SongStepNumbers? of(ChordTimeline timeline, {ChordKey? songKey}) {
    final key = songKey ?? timeline.key;
    final finderFirstNote = firstNoteOf(timeline);
    if (key.root == null || finderFirstNote == null) return null;
    return SongStepNumbers._(
      firstNote: key.root!,
      semitonesAbove: pitchClass(key.root! - finderFirstNote),
      isMinor: key.isMinor,
    );
  }

  /// The note that is 1, before Pitch and capo.
  final int firstNote;

  /// The key they count from, before Pitch and capo.
  ChordKey get key => ChordKey(firstNote, isMinor: _isMinor);

  /// From the finder's first note up to [firstNote].
  final int _semitonesAbove;
  final bool _isMinor;

  String numberOf(ProgressionStep step) =>
      stepNumber(pitchClass(step.semitones - _semitonesAbove), isMinor: _isMinor);

  List<String> numbersOf(FoundProgression progression) => progression.steps.map(numberOf).toList();

  /// In a minor key a loop is usually written from 1, as 1-6-3-7. [progression] starts there when its
  /// name allows that start too; otherwise the start is what gives it its name. A loop without a usual
  /// name and a chain stay as the song starts them, and a phrase as its rounds start.
  FoundProgression inUsualOrder(FoundProgression progression, List<KnownProgression> known) {
    final steps = progression.steps;
    final start = steps.indexWhere((step) => step.semitones == _semitonesAbove);
    if (!_isMinor || progression.name == null || progression.isPhrase || start <= 0) {
      return progression;
    }
    final fromOne = [...steps.skip(start), ...steps.take(start)];
    final hasSameName = known.any(
      (other) =>
          other.hasUsualName &&
          !other.isChain &&
          other.name == progression.name &&
          other.steps.length == steps.length &&
          _isWrittenAs(other, fromOne),
    );
    return hasSameName ? progression.withSteps(fromOne) : progression;
  }

  static bool _isWrittenAs(KnownProgression known, List<ProgressionStep> steps) =>
      Iterable<int>.generate(
        steps.length,
      ).every((i) => known.steps[i].semitones == steps[i].semitones);
}
