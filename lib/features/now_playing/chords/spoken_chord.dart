import '../../../core/l10n/app_localizations.dart';
import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chord_numerals.dart';
import '../../../data/chords/chord_timeline.dart';
import '../../../shared/song_lists/progression_words.dart';
import 'shown_chords.dart';

/// [name] as the screen reader says it, the same in each notation: B♭maj7 is "B flat major seven". Null is "No chord".
String spokenChord(AppLocalizations l10n, ChordName? name) =>
    name == null ? l10n.chordsNoChord : _spoken(l10n, name);

/// [item] as it shows: "A minor seven", and with its numeral "A minor seven, number 6". Where only the
/// numeral shows it is said first.
String spokenItem(AppLocalizations l10n, ShownChords chords, TimelineChord item) {
  final name = spokenChord(l10n, chords.nameOf(item));
  final numeral = chords.numeralOf(item);
  if (numeral == null) return name;
  final number = spokenNumeral(l10n, numeral);
  return (chords.isNumbersOnly ? [number, name] : [name, number]).join(', ');
}

/// What stands in the place of [item]'s name. A numeral under it is said on its own.
String spokenLabel(AppLocalizations l10n, ShownChords chords, TimelineChord item) =>
    chords.isNumbersOnly ? spokenItem(l10n, chords, item) : spokenChord(l10n, chords.nameOf(item));

/// ♭VII7 is "number flat 7": the chord's name says already what kind of chord it is.
String spokenNumeral(AppLocalizations l10n, ChordNumeral numeral) =>
    l10n.chordsSpokenNumber(spokenProgression(l10n, [numeral.step], null));

/// A♯ is "A sharp".
String spokenNote(AppLocalizations l10n, String note) =>
    [for (final part in _parts.allMatches(note)) _word(l10n, part[0]!)].join(' ');

/// Note letters, words, numbers and signs of a written name. The brackets are not said.
final RegExp _parts = RegExp(r'[A-G]|♭|♯|maj|M|m|dim|°|ø|aug|\+|sus|add|\d+|/(?=[A-G])');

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
  'maj' || 'M' => l10n.chordsSpokenPart('major'),
  'm' => l10n.chordsSpokenPart('minor'),
  '/' => l10n.chordsSpokenPart('over'),
  '°' => l10n.chordsSpokenPart('dim'),
  '+' => l10n.chordsSpokenPart('aug'),
  'ø' => ['m', '7', '♭', '5'].map((part) => _word(l10n, part)).join(' '),
  'dim' || 'aug' || 'sus' || 'add' => l10n.chordsSpokenPart(part),
  _ when int.tryParse(part) != null => l10n.chordsSpokenPart('n$part'),
  _ => part,
};
