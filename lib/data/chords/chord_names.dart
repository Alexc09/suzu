import 'package:flutter/foundation.dart' show immutable;

import 'chord_quality.dart';

const List<String> _sharpNames = [
  'C', 'C♯', 'D', 'D♯', 'E', 'F', 'F♯', 'G', 'G♯', 'A', 'A♯', 'B', //
];
const List<String> _flatNames = [
  'C', 'D♭', 'D', 'E♭', 'E', 'F', 'G♭', 'G', 'A♭', 'A', 'B♭', 'B', //
];
const Set<int> _flatMajorKeys = {5, 10, 3, 8, 1};
const Set<int> _flatMinorKeys = {2, 7, 0, 5, 10, 3};

/// The key that decides between sharps and flats. An unknown key is written with sharps.
@immutable
class ChordKey {
  const ChordKey(this.root, {this.isMinor = false});

  final int? root;
  final bool isMinor;

  /// The key after Pitch and capo.
  ChordKey movedBy(int semitones) =>
      root == null ? this : ChordKey(pitchClass(root! + semitones), isMinor: isMinor);

  bool get usesFlats => (isMinor ? _flatMinorKeys : _flatMajorKeys).contains(root);

  /// A song's key tag, such as `Eb major` or `C# minor`; null when it is none.
  static ChordKey? ofTag(String? musicalKey) {
    final match = _keyTag.firstMatch(musicalKey ?? '');
    if (match == null) return null;
    final sign = switch (match[2]) {
      '#' => 1,
      'b' => -1,
      _ => 0,
    };
    return ChordKey(
      pitchClass(_sharpNames.indexOf(match[1]!) + sign),
      isMinor: match[3] == 'minor',
    );
  }

  static final RegExp _keyTag = RegExp(r'^([A-G])([#b]?) (major|minor)$');

  String noteName(int note) => (usesFlats ? _flatNames : _sharpNames)[pitchClass(note)];

  @override
  bool operator ==(Object other) =>
      other is ChordKey && other.root == root && other.isMinor == isMinor;

  @override
  int get hashCode => Object.hash(root, isMinor);
}

/// A chord's name in the parts the screen draws at different sizes.
typedef ChordName = ({String root, String rest});

ChordName chordName(
  PlayedChord chord,
  ChordKey key, {
  ChordNotation notation = ChordNotation.full,
}) => _named(chord, key, ChordQuality.of(chord.quality).text(notation), hasBass: true);

/// The full name first, then shorter ones for a small place: without the part in brackets, then also
/// without the bass note.
List<ChordName> chordNames(
  PlayedChord chord,
  ChordKey key, {
  ChordNotation notation = ChordNotation.full,
}) {
  final full = ChordQuality.of(chord.quality).text(notation);
  final short = ChordQuality.of(chord.quality).shortText(notation);
  return [
    _named(chord, key, full, hasBass: true),
    if (short != full) _named(chord, key, short, hasBass: true),
    if (chord.bass != null) _named(chord, key, short, hasBass: false),
  ];
}

ChordName _named(PlayedChord chord, ChordKey key, String text, {required bool hasBass}) {
  final bass = hasBass ? chord.bass : null;
  return (
    root: key.noteName(chord.root),
    rest: text + (bass == null ? '' : '/${key.noteName(bass)}'),
  );
}
