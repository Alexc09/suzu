import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_quality.dart';
import '../../../data/chords/chord_shapes.dart';
import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/known_progressions.dart';
import '../../../data/chords/progression_steps.dart';

/// A song's chords as the user plays them: moved with Pitch, minus the capo.
class ShownChords {
  ShownChords({required this.timeline, required this.settings, required this.pitchSemitones})
    : _heldBy = pitchSemitones - settings.capo;

  final ChordTimeline timeline;
  final ChordsSettings settings;
  final int pitchSemitones;
  final int _heldBy;

  ChordInstrument get instrument => settings.instrument;
  bool get isLeftHanded => settings.isLeftHanded;

  /// The key of the names shown.
  late final ChordKey key = timeline.key.movedBy(_heldBy);

  /// What the hand holds; null for "no chord".
  PlayedChord? heldOf(TimelineChord item) => playedChord(item.chord, semitones: _heldBy);

  ChordName? nameOf(TimelineChord item) => switch (heldOf(item)) {
    final held? => chordName(held, key),
    null => null,
  };

  /// The full name first, then shorter ones for a small place; empty for "no chord".
  List<ChordName> namesOf(TimelineChord item) => switch (heldOf(item)) {
    final held? => chordNames(held, key),
    null => const [],
  };

  /// Without a capo: the bass note, when the shape leaves it out.
  String? bassNoteOf(TimelineChord item) {
    final held = heldOf(item);
    if (held == null || settings.isOverview || settings.capo > 0) return null;
    return isBassInShape(held, instrument) ? null : key.noteName(held.bass!);
  }

  /// Some chords of this song have the line "Bass note: E". Its place then stays at every chord, so the
  /// shapes keep their size.
  late final bool hasBassNotes = timeline.items.any((item) => bassNoteOf(item) != null);

  /// Whether [ShapeLine] takes room at [item].
  bool hasLineAt(TimelineChord item) => hasBassNotes || heardNameOf(item) != null;

  /// With a capo: the chord one hears.
  ChordName? heardNameOf(TimelineChord item) {
    final heard = playedChord(item.chord, semitones: pitchSemitones);
    if (settings.capo == 0 || heard == null) return null;
    return chordName(heard, timeline.key.movedBy(pitchSemitones));
  }

  /// The chords of a progression in short, as the hand holds them: C, Am, Dm, G. Empty without a key.
  List<ChordName> namesOfProgression(List<ProgressionStep> steps) =>
      switch (firstNoteOf(timeline)) {
        final first? => [
          for (final step in steps)
            chordName((
              root: pitchClass(first + step.semitones + _heldBy),
              quality: plainQualityOf(timeline, step),
              bass: null,
            ), key),
        ],
        null => const [],
      };

  /// The note that a progression's 1 stands for; null without a key.
  String? get firstNoteName => switch (firstNoteOf(timeline)) {
    final first? => key.noteName(first + _heldBy),
    null => null,
  };
}
