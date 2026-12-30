import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_numerals.dart';
import '../../../data/chords/chord_quality.dart';
import '../../../data/chords/chord_shapes.dart';
import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/known_progressions.dart';
import '../../../data/chords/progression_steps.dart';

/// A song's chords as the user plays them: moved with Pitch, minus the capo.
class ShownChords {
  ShownChords({
    required this.timeline,
    required this.settings,
    required this.pitchSemitones,
    this.numeralsKey,
  }) : _heldBy = pitchSemitones - settings.capo;

  final ChordTimeline timeline;
  final ChordsSettings settings;
  final int pitchSemitones;

  /// The song's key that the numerals count from, before Pitch and capo. Null: none are shown.
  final ChordKey? numeralsKey;
  final int _heldBy;

  ChordInstrument get instrument => settings.instrument;
  bool get isLeftHanded => settings.isLeftHanded;

  /// The key of the names shown.
  late final ChordKey key = held(timeline.key);

  /// A [key] of the song as the hand holds it.
  ChordKey held(ChordKey key) => key.movedBy(_heldBy);

  /// What the hand holds; null for "no chord".
  PlayedChord? heldOf(TimelineChord item) => playedChord(item.chord, semitones: _heldBy);

  ChordName? nameOf(TimelineChord item) => switch (heldOf(item)) {
    final held? => chordName(held, key, notation: settings.notation),
    null => null,
  };

  /// The full name first, then shorter ones for a small place; empty for "no chord".
  List<ChordName> namesOf(TimelineChord item) => switch (heldOf(item)) {
    final held? => chordNames(held, key, notation: settings.notation),
    null => const [],
  };

  /// The numeral stands in the name's place.
  bool get isNumbersOnly => numeralsKey != null && settings.tableLabels == ChordTableLabels.numbers;

  /// The numeral stands under the name.
  bool get hasNumeralsBelow => numeralsKey != null && !isNumbersOnly;

  /// What stands in the name's place, as [namesOf].
  List<ChordName> labelsOf(TimelineChord item) =>
      isNumbersOnly ? numeralOf(item)?.names ?? const [] : namesOf(item);

  /// The chord's place in the key, the same with any Pitch and capo; null for "no chord", and when
  /// numerals are not shown.
  ChordNumeral? numeralOf(TimelineChord item) => switch ((playedChord(item.chord), numeralsKey)) {
    (final chord?, final key?) => chordNumeral(chord, key, notation: settings.notation),
    _ => null,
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
    return chordName(heard, timeline.key.movedBy(pitchSemitones), notation: settings.notation);
  }

  /// The chords of a progression in short, as the hand holds them: C, Am, Dm, G. Written with the
  /// sharps or flats of [key], which is [held]. Empty without a key.
  List<ChordName> namesOfProgression(List<ProgressionStep> steps, {required ChordKey key}) =>
      switch (firstNoteOf(timeline)) {
        final first? => [
          for (final step in steps)
            chordName(
              (
                root: pitchClass(first + step.semitones + _heldBy),
                quality: plainQualityOf(timeline, step),
                bass: null,
              ),
              key,
              notation: settings.notation,
            ),
        ],
        null => const [],
      };
}
