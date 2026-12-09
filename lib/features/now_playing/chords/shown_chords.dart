import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_quality.dart';
import '../../../data/chords/chord_shapes.dart';
import '../../../data/chords/chord_timeline.dart';
import '../../../data/chords/chords_settings.dart';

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

  /// With a capo: the chord one hears.
  String? heardNameOf(TimelineChord item) {
    final heard = playedChord(item.chord, semitones: pitchSemitones);
    if (settings.capo == 0 || heard == null) return null;
    final name = chordName(heard, timeline.key.movedBy(pitchSemitones));
    return name.root + name.rest;
  }
}
