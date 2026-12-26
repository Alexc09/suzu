import 'app_localizations.dart';

/// The notes a song's key can have, as the song analysis writes them.
const List<String> keyNotes = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'];

enum KeyScale { major, minor }

/// "C# major" split into its note and scale; null when it isn't one of [keyNotes] and a scale.
({String note, KeyScale scale})? parseKey(String? musicalKey) {
  final parts = musicalKey?.split(' ');
  if (parts == null || parts.length != 2 || !keyNotes.contains(parts[0])) {
    return null;
  }
  final scale = KeyScale.values.where((s) => s.name == parts[1]).firstOrNull;
  return scale == null ? null : (note: parts[0], scale: scale);
}

/// "C# major" in the user's language ("Cis-Dur"); the stored text when it can't be read. Only to
/// show: rules, fixes and backups keep the stored text.
String keyText(AppLocalizations l10n, String musicalKey) {
  final key = parseKey(musicalKey);
  if (key == null) return musicalKey;
  return l10n.tagFixKeyValue(noteText(l10n, key.note), key.scale.name);
}

/// A key note's name ("C#" is selected as "Cs" in the ARB).
String noteText(AppLocalizations l10n, String note) =>
    l10n.tagFixNoteName(note.replaceAll('#', 's'));
