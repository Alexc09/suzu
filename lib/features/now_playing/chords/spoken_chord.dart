import '../../../core/l10n/app_localizations.dart';
import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_numerals.dart';
import '../../../data/chords/chord_timeline.dart';
import '../../../shared/song_lists/progression_words.dart';
import 'shown_chords.dart';

/// [name] as the screen reader says it: B♭maj7 is "B flat major seven". Null is "No chord".
String spokenChord(AppLocalizations l10n, ChordName? name) =>
    name == null ? l10n.chordsNoChord : _spoken(l10n, name);

/// [item] as it shows: "A minor seven", and with its numeral "A minor seven, number 6".
String spokenItem(AppLocalizations l10n, ShownChords chords, TimelineChord item) => [
  spokenChord(l10n, chords.nameOf(item)),
  if (chords.numeralOf(item) case final numeral?) spokenNumeral(l10n, numeral),
].join(', ');

/// ♭VII7 is "number flat 7": the chord's name says already what kind of chord it is.
String spokenNumeral(AppLocalizations l10n, ChordNumeral numeral) =>
    l10n.chordsSpokenNumber(spokenProgression(l10n, [numeral.step], null));

/// A♯ is "A sharp".
String spokenNote(AppLocalizations l10n, String note) =>
    [for (final part in _parts.allMatches(note)) _word(l10n, part[0]!)].join(' ');

/// Note letters, words, numbers and signs of a written name. The brackets are not said.
final RegExp _parts = RegExp(r'[A-G]|♭|♯|maj|m|dim|aug|sus|add|\d+|/(?=[A-G])');

String _spoken(AppLocalizations l10n, ChordName name) {
  // "C" alone is C major, and C(♭5) must not sound like C♭5.
  final isPlainMajor = RegExp(r'^($|\(|/[A-G])').hasMatch(name.rest);
  return [
    for (final part in _parts.allMatches(name.root)) _word(l10n, part[0]!),
    if (isPlainMajor) l10n.chordsSpokenPart('major'),
    for (final part in _parts.allMatches(name.rest)) _word(l10n, part[0]!),
  ].join(' ');
}

String _word(AppLocalizations l10n, String part) => switch (part) {
  '♭' => l10n.chordsSpokenPart('flat'),
  '♯' => l10n.chordsSpokenPart('sharp'),
  'maj' => l10n.chordsSpokenPart('major'),
  'm' => l10n.chordsSpokenPart('minor'),
  '/' => l10n.chordsSpokenPart('over'),
  'dim' || 'aug' || 'sus' || 'add' => l10n.chordsSpokenPart(part),
  _ when int.tryParse(part) != null => l10n.chordsSpokenPart('n$part'),
  _ => part,
};
