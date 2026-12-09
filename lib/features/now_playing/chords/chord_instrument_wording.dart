import '../../../core/l10n/app_localizations.dart';
import '../../../data/chords/chord_shapes.dart';

extension ChordInstrumentWording on ChordInstrument {
  String label(AppLocalizations l10n) => switch (this) {
    ChordInstrument.guitar => l10n.chordsGuitar,
    ChordInstrument.piano => l10n.chordsPiano,
    ChordInstrument.bass => l10n.chordsBass,
    ChordInstrument.ukulele => l10n.chordsUkulele,
  };
}
