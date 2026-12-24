import 'package:flutter/foundation.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/genre_name.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/data/logic/whisper_languages.dart';

import 'wrong_tag_data.dart';

// List sizes from spec §4.12. They belong in `assets/config/tuning.json`
// with the other list sizes; the screen report asks for that move.

/// Most choices a style or language search shows ("Keep typing to see more.").
const int maxChoicesShown = 30;

/// Biggest styles listed after the AI's guesses when nothing is typed.
const int biggestStylesShown = 8;

/// Most common languages listed after the AI's guess when nothing is typed.
const int commonLanguagesShown = 6;

/// The tempo field's range in BPM (spec §4.12).
const int minTempoBpm = 40;
const int maxTempoBpm = 250;

/// Key notes in the order the key picker shows them (spec §4.12).
const List<String> keyNotes = ['C', 'C#', 'D', 'Eb', 'E', 'F', 'F#', 'G', 'Ab', 'A', 'Bb', 'B'];

/// The two scales of a key, as stored in "C# major".
enum KeyScale { major, minor }

/// A style the user can pick, with what its row shows.
@immutable
class StyleOption {
  const StyleOption({required this.label, required this.aiScore, required this.songCount});

  /// "Pop---K-pop".
  final String label;

  /// The AI's score when this style is one of its guesses for the song.
  final double? aiScore;
  final int songCount;
}

/// A language the user can pick.
@immutable
class LanguageOption {
  const LanguageOption({required this.code, required this.isAiGuess, required this.songCount});
  final String code;
  final bool isAiGuess;
  final int songCount;
}

/// Up to [maxChoicesShown] options, and whether more matched.
typedef Options<T> = ({List<T> shown, bool hasMore});

Options<T> _capped<T>(List<T> all) =>
    (shown: all.take(maxChoicesShown).toList(), hasMore: all.length > maxChoicesShown);

/// Style choices for [query] (spec §4.12): with nothing typed, the AI's
/// guesses then the biggest styles; with text, the app's one search rule
/// (spec §0) over every style the AI knows. A style under two groups is one choice.
Options<StyleOption> styleOptions(WrongTagData data, String query, AppLocalizations l10n) {
  final scoreByStyle = {
    for (final guess in data.styleGuesses) styleIdentity(guess.label): guess.score,
  };
  final songCountByStyle = {
    for (final MapEntry(key: label, value: count) in data.songCountByStyle.entries)
      styleIdentity(label): count,
  };
  int songCountOf(String label) => songCountByStyle[styleIdentity(label)] ?? 0;
  StyleOption option(String label) => StyleOption(
    label: label,
    aiScore: scoreByStyle[styleIdentity(label)],
    songCount: songCountOf(label),
  );
  final typed = query.trim();
  if (typed.isEmpty) {
    final biggest = data.songCountByStyle.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    final labels = _oncePerStyle([
      for (final guess in data.styleGuesses) guess.label,
      for (final entry in biggest.take(biggestStylesShown)) entry.key,
    ]);
    return _capped([for (final label in labels) option(label)]);
  }
  final index = SearchIndex([
    for (final label in _oncePerStyle([...data.songCountByStyle.keys, ...data.knownStyles]))
      SearchItem(
        kind: SearchKind.label,
        key: label,
        text: shortStyleName(label),
        otherNames: genreSearchNames(l10n, styleGroupName(label)),
        count: songCountOf(label),
      ),
  ]);
  return _capped([for (final hit in index.search(typed)) option(hit.item.key)]);
}

/// [labels] with only the first label of each style.
Iterable<String> _oncePerStyle(Iterable<String> labels) {
  final seen = <String>{};
  return labels.where((label) => seen.add(styleIdentity(label))).toList();
}

/// Language choices for [query] (spec §4.12): with nothing typed, the AI's
/// guess then the most common languages; with text, every language the AI
/// can name.
Options<LanguageOption> languageOptions(WrongTagData data, String query, AppLocalizations l10n) {
  final aiGuess = data.aiLanguageCode;
  LanguageOption option(String code) => LanguageOption(
    code: code,
    isAiGuess: code == aiGuess,
    songCount: data.songCountByLanguage[code] ?? 0,
  );
  final typed = query.trim();
  if (typed.isEmpty) {
    final common = data.songCountByLanguage.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    final codes = <String>{
      ?aiGuess,
      for (final entry in common.take(commonLanguagesShown)) entry.key,
    };
    return _capped([for (final code in codes) option(code)]);
  }
  final index = SearchIndex([
    for (final code in whisperLanguageNames.keys)
      SearchItem(
        kind: SearchKind.label,
        key: code,
        text: languageName(code, l10n),
        count: data.songCountByLanguage[code] ?? 0,
      ),
  ]);
  return _capped([for (final hit in index.search(typed)) option(hit.item.key)]);
}

/// "Half" and "Double" tempo suggestions inside the allowed range; null
/// when out of range (spec §4.12: guesses are often half or double).
({int? half, int? double}) tempoSuggestions(double aiBpm) {
  final half = (aiBpm / 2).round();
  final twice = (aiBpm * 2).round();
  return (half: half >= minTempoBpm ? half : null, double: twice <= maxTempoBpm ? twice : null);
}

int clampTempo(int bpm) => bpm.clamp(minTempoBpm, maxTempoBpm);

/// "C# major" split into its note and scale; null when it isn't one of the
/// picker's notes and scales.
({String note, KeyScale scale})? parseKey(String? musicalKey) {
  final parts = musicalKey?.split(' ');
  if (parts == null || parts.length != 2 || !keyNotes.contains(parts[0])) {
    return null;
  }
  final scale = KeyScale.values.where((s) => s.name == parts[1]).firstOrNull;
  return scale == null ? null : (note: parts[0], scale: scale);
}

/// The stored form of a key: "C# major".
String keyValue(String note, KeyScale scale) => '$note ${scale.name}';
