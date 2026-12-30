import '../../platform/models.dart' show SongChord;

/// The kinds of chord the analysis can name, most familiar first: that order decides which simpler
/// chord stands in when two fit equally well ([simplerQuality]).
const List<String> chordQualityNames = [
  '', 'm', '7', 'M7', 'm7', 'dim', 'dim7', 'm7-5', 'aug', 'sus2', 'sus4', '6', 'm6', '7(9)', //
  'add9', '5', '-5', '7-5', 'mM7', 'aug7', 'augM7', '7sus4', 'madd9', '69', 'm69', //
  'M7(9)', 'm7(9)', '7(13)', '7(b9)', '7(#9)', '7(#11)', '7(b13)', '7-5(b13)', 'M7(b9)', //
  'M7(13)', 'M7(#11)', 'm7(11)', 'm7(13)', 'm7(b9)', 'mM7(9)', 'mM7(13)', 'aug7(9)', //
  'augM7(#9)', 'add9(#11)', 'm7-5(b9)', '7(9,13)', '7(9,b13)', '7(9,#11)', '7(b9,#9)', //
  '7(b9,13)', '7(b9,b13)', '7(b9,#11)', '7(#9,13)', '7(#9,b13)', '7(#11,13)', 'm7(9,11)', //
  'm7(9,13)', 'M7(9,13)', 'M7(9,#11)', '7(9,#11,13)', '7(9,#11,b13)', 'M7(9,#11,13)', //
];

const int semitonesInOctave = 12;

/// Higher than this above the root, a note moves down an octave so one hand can reach the chord.
const int _highestNoteAboveRoot = 15;

/// Base of a kind: its notes above the root, and what is written after the root.
const Map<String, ({List<int> notes, String text})> _bases = {
  '': (notes: [0, 4, 7], text: ''),
  'm': (notes: [0, 3, 7], text: 'm'),
  '5': (notes: [0, 7], text: '5'),
  // In brackets: "C♭5" would read as C flat.
  '-5': (notes: [0, 4, 6], text: '(♭5)'),
  'dim': (notes: [0, 3, 6], text: 'dim'),
  'aug': (notes: [0, 4, 8], text: 'aug'),
  'sus2': (notes: [0, 2, 7], text: 'sus2'),
  'sus4': (notes: [0, 5, 7], text: 'sus4'),
  '6': (notes: [0, 4, 7, 9], text: '6'),
  '7': (notes: [0, 4, 7, 10], text: '7'),
  'M7': (notes: [0, 4, 7, 11], text: 'maj7'),
  'm6': (notes: [0, 3, 7, 9], text: 'm6'),
  'm7': (notes: [0, 3, 7, 10], text: 'm7'),
  'mM7': (notes: [0, 3, 7, 11], text: 'm(maj7)'),
  '7-5': (notes: [0, 4, 6, 10], text: '7♭5'),
  'm7-5': (notes: [0, 3, 6, 10], text: 'm7♭5'),
  'aug7': (notes: [0, 4, 8, 10], text: 'aug7'),
  'augM7': (notes: [0, 4, 8, 11], text: 'aug(maj7)'),
  '7sus4': (notes: [0, 5, 7, 10], text: '7sus4'),
  'dim7': (notes: [0, 3, 6, 9], text: 'dim7'),
  'add9': (notes: [0, 4, 7, 14], text: 'add9'),
  'madd9': (notes: [0, 3, 7, 14], text: 'm(add9)'),
  '69': (notes: [0, 4, 7, 9, 14], text: '6/9'),
  'm69': (notes: [0, 3, 7, 9, 14], text: 'm6/9'),
};

const Map<String, int> _addedNotes = {
  'b9': 13, '9': 14, '#9': 15, '11': 17, '#11': 18, 'b13': 20, '13': 21, //
};

/// What a kind of chord is made of.
class ChordQuality {
  const ChordQuality._(this.name, this.notes, this.text);

  /// The analysis' own name.
  final String name;

  /// Steps above the root, the root (0) first.
  final List<int> notes;

  /// What is written after the root, with ♯ and ♭.
  final String text;

  /// [text] without what is in brackets, in the analysis' name and as written: m(maj7) is m.
  String get textWithoutBrackets {
    final bracket = name.indexOf('(');
    final base = _bases[bracket < 0 ? name : name.substring(0, bracket)]!.text;
    return base.replaceFirst(RegExp(r'\(.*\)'), '');
  }

  /// [text] for a small place: C9 is as short as C7, and says more.
  String get shortText {
    final plain = textWithoutBrackets;
    return plain.length < text.length ? plain : text;
  }

  /// The same notes inside one octave.
  Set<int> get pitchClasses => {for (final note in notes) note % semitonesInOctave};

  static final Map<String, ChordQuality> _known = {
    for (final name in chordQualityNames) name: _parse(name),
  };

  static bool isKnown(String name) => _known.containsKey(name);

  /// A name this app does not know reads as major: the root is still right.
  static ChordQuality of(String name) => _known[name] ?? _known['']!;

  static ChordQuality _parse(String name) {
    final bracket = name.indexOf('(');
    final base = _bases[bracket < 0 ? name : name.substring(0, bracket)]!;
    if (bracket < 0) return ChordQuality._(name, base.notes, base.text);
    final added = name.substring(bracket + 1, name.length - 1).split(',');
    // 7(9,13) is written 13: the highest plain number takes the 7's place, changed ones follow.
    final plain = added.where((note) => int.tryParse(note) != null).lastOrNull;
    final changed = added.where((note) => int.tryParse(note) == null);
    final text =
        (plain == null ? base.text : base.text.replaceFirst('7', plain)) +
        changed.map((note) => note.replaceFirst('b', '♭').replaceFirst('#', '♯')).join();
    return ChordQuality._(name, [
      ...base.notes,
      for (final note in added)
        _addedNotes[note]! > _highestNoteAboveRoot
            ? _addedNotes[note]! - semitonesInOctave
            : _addedNotes[note]!,
    ], text);
  }
}

/// The chord to show instead when [name] has no shape: the fullest of [available] with only notes
/// of [name], so a shape never has a wrong note (C13♭9 → C7). Null when none fits.
String? simplerQuality(String name, bool Function(String name) available) {
  final wanted = ChordQuality.of(name).pitchClasses;
  String? best;
  var bestCount = 0;
  for (final candidate in chordQualityNames) {
    if (!available(candidate)) continue;
    final notes = ChordQuality.of(candidate).pitchClasses;
    if (notes.length > bestCount && wanted.containsAll(notes)) {
      best = candidate;
      bestCount = notes.length;
    }
  }
  return best;
}

/// A chord to name and draw: what is heard, or with a capo what the hand holds.
typedef PlayedChord = ({int root, String quality, int? bass});

int pitchClass(int note) => note % semitonesInOctave;

/// [chord] moved by [semitones] (Pitch, minus the capo); null for "no chord".
PlayedChord? playedChord(SongChord chord, {int semitones = 0}) {
  final root = chord.rootPitchClass;
  if (root == null) return null;
  final bass = chord.bassPitchClass;
  return (
    root: pitchClass(root + semitones),
    quality: chord.quality,
    bass: bass == null || bass == root ? null : pitchClass(bass + semitones),
  );
}
