import '../config/tuning.dart';
import '../database/enums.dart';
import 'mood_instrument_tags.dart';
import 'whisper_languages.dart';

export 'mood_instrument_tags.dart';

/// The AI's label guesses for one song.
class SongLabelGuesses {
  const SongLabelGuesses({
    required this.songId,
    required this.styles,
    required this.styleScores,
    required this.hasVocals,
    required this.languageCode,
    required this.languageProbability,
    this.scores = MoodInstrumentScores.none,
  });

  final int songId;

  /// Style guesses, best first ("Pop---K-pop"); [styleScores] matches by index.
  final List<String> styles;
  final List<double> styleScores;
  final bool hasVocals;
  final String? languageCode;
  final double? languageProbability;

  /// Raw mood and instrument scores.
  final MoodInstrumentScores scores;
}

/// A user correction (see `LabelFixAction`). [songId] is null for
/// library-wide fixes (hide a label).
class UserLabelFix {
  const UserLabelFix({
    required this.songId,
    required this.field,
    required this.action,
    required this.value,
  });

  final int? songId;
  final LabelField field;
  final LabelFixAction action;
  final String? value;
}

/// Value the user picks for "Instrumental" / "Has singing" fixes.
abstract final class VocalsValue {
  static const String instrumental = 'instrumental';
  static const String voice = 'voice';
}

class LabelCount {
  const LabelCount(this.kind, this.label, this.songCount);
  final LabelKind kind;

  /// Full style label ("Pop---K-pop") or language code ("ko").
  final String label;
  final int songCount;

  @override
  bool operator ==(Object other) =>
      other is LabelCount &&
      other.kind == kind &&
      other.label == label &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(kind, label, songCount);

  @override
  String toString() => 'LabelCount(${kind.name}, $label, $songCount)';
}

/// Labels of every song after the counting rules and the user's fixes.
class LibraryLabels {
  const LibraryLabels({
    required this.stylesBySongId,
    required this.languageBySongId,
    required this.styleCounts,
    required this.languageCounts,
    this.allStyleCounts = const [],
    this.allLanguageCounts = const [],
    this.families = const FamilyLabels(),
  });

  /// Full style labels per song, as the AI and the user's fixes gave them
  /// (not merged by short name).
  final Map<int, Set<String>> stylesBySongId;

  /// Only songs that show a language.
  final Map<int, String> languageBySongId;

  /// Most songs first, ties by label; hidden labels left out. Styles with
  /// the same short name under two groups ("Electronic---Trip Hop",
  /// "Hip Hop---Trip Hop") are one entry: its label is the alphabetically
  /// first full label, and each song counts once (spec §6.7).
  final List<LabelCount> styleCounts;
  final List<LabelCount> languageCounts;

  /// Like [styleCounts] and [languageCounts], hidden labels included (the
  /// label picker shows them).
  final List<LabelCount> allStyleCounts;
  final List<LabelCount> allLanguageCounts;

  /// Mood and Instrument tags per song and their counts, after the rules
  /// and the user's fixes.
  final FamilyLabels families;

  /// Songs that show [tag], by id.
  List<int> songIdsWithMood(SongMood tag) => [
    for (final MapEntry(key: songId, value: tags) in families.moodsBySongId.entries)
      if (tags.contains(tag)) songId,
  ]..sort();

  /// Songs that show [tag], by id.
  List<int> songIdsWithInstrument(InstrumentTag tag) => [
    for (final MapEntry(key: songId, value: tags) in families.instrumentsBySongId.entries)
      if (tags.contains(tag)) songId,
  ]..sort();

  /// Songs under [style] or any style with the same short name, by id.
  List<int> songIdsWithStyle(String style) {
    return [
      for (final entry in stylesBySongId.entries)
        if (entry.value.any((s) => isSameStyle(s, style))) entry.key,
    ]..sort();
  }

  /// The merged count that [style] belongs to (hidden ones included), or
  /// null when no song has it. Use it to find a pinned full label's entry.
  LabelCount? styleCountFor(String style) {
    for (final count in allStyleCounts) {
      if (isSameStyle(count.label, style)) return count;
    }
    return null;
  }

  List<int> songIdsWithLanguage(String languageCode) => [
    for (final entry in languageBySongId.entries)
      if (entry.value == languageCode) entry.key,
  ]..sort();
}

/// Applies the counting rules, then the user's fixes in [fixes] order
/// (oldest first, so the latest fix wins).
///
/// - A song counts under a style that is among its first `styleTopGuesses`
///   guesses with a score of at least `styleMinScore`.
/// - A language shows only for songs with singing and a language confidence
///   of at least `languageMinConfidence`.
/// - Fixes: "Not X" removes (a style under each of its groups, see [isSameStyle]), "pick the right value" adds (style) or replaces
///   (language), "don't tag" clears, "Instrumental" also clears the
///   language, and "Hide this label" leaves the label out of the counts.
/// - Mood and Instrument tags follow `computeFamilyLabels`, with their own
///   fixes in [familyFixes].
LibraryLabels computeLibraryLabels(
  List<SongLabelGuesses> songs,
  List<UserLabelFix> fixes,
  LabelTuning tuning, {
  List<TagFamilyFix> familyFixes = const [],
}) {
  final fixesBySong = <int, List<UserLabelFix>>{};
  final hiddenStyles = <String>{};
  final hiddenLanguages = <String>{};
  for (final fix in fixes) {
    if (fix.action == LabelFixAction.hide) {
      final value = fix.value;
      if (value == null) continue; // A hide without a label hides nothing.
      if (fix.field == LabelField.style) hiddenStyles.add(styleIdentity(value));
      if (fix.field == LabelField.language) hiddenLanguages.add(value);
    } else if (fix.songId != null) {
      (fixesBySong[fix.songId!] ??= []).add(fix);
    }
  }

  final stylesBySongId = <int, Set<String>>{};
  final languageBySongId = <int, String>{};
  for (final song in songs) {
    final state = _SongLabelState.fromGuesses(song, tuning);
    for (final fix in fixesBySong[song.songId] ?? const <UserLabelFix>[]) {
      state.apply(fix);
    }
    stylesBySongId[song.songId] = state.styles;
    final language = state.languageCode;
    if (language != null) languageBySongId[song.songId] = language;
  }

  return LibraryLabels(
    stylesBySongId: stylesBySongId,
    languageBySongId: languageBySongId,
    styleCounts: _mergedStyleCounts(stylesBySongId, hiddenStyles),
    languageCounts: _counts(LabelKind.language, languageBySongId.values, hiddenLanguages),
    allStyleCounts: _mergedStyleCounts(stylesBySongId, const {}),
    allLanguageCounts: _counts(LabelKind.language, languageBySongId.values, const {}),
    families: computeFamilyLabels(
      [for (final song in songs) (songId: song.songId, scores: song.scores)],
      familyFixes,
      tuning,
    ),
  );
}

class _SongLabelState {
  _SongLabelState(this.styles, this.hasVocals, this.languageCode);

  factory _SongLabelState.fromGuesses(SongLabelGuesses song, LabelTuning tuning) {
    final styles = <String>{
      for (var i = 0; i < song.styles.length && i < tuning.styleTopGuesses; i++)
        if (song.styleScores[i] >= tuning.styleMinScore) song.styles[i],
    };
    final isConfident = (song.languageProbability ?? 0) >= tuning.languageMinConfidence;
    return _SongLabelState(
      styles,
      song.hasVocals,
      song.hasVocals && isConfident ? song.languageCode : null,
    );
  }

  final Set<String> styles;
  bool hasVocals;
  String? languageCode;

  void apply(UserLabelFix fix) {
    switch (fix.field) {
      case LabelField.style:
        _applyStyle(fix);
      case LabelField.language:
        _applyLanguage(fix);
      case LabelField.vocals:
        _applyVocals(fix);
      case LabelField.bpm || LabelField.key || LabelField.longFile:
        break; // These fields carry no Styles-tab label.
    }
  }

  void _applyStyle(UserLabelFix fix) {
    final value = fix.value;
    switch (fix.action) {
      case LabelFixAction.remove:
        if (value != null) styles.removeWhere((style) => isSameStyle(style, value));
      case LabelFixAction.set:
        if (value != null) styles.add(value);
      case LabelFixAction.clear:
        styles.clear();
      case LabelFixAction.hide:
        break; // Handled library-wide.
    }
  }

  void _applyLanguage(UserLabelFix fix) {
    switch (fix.action) {
      case LabelFixAction.remove:
        if (fix.value == languageCode) languageCode = null;
      case LabelFixAction.set:
        languageCode = fix.value;
      case LabelFixAction.clear:
        languageCode = null;
      case LabelFixAction.hide:
        break; // Handled library-wide.
    }
  }

  void _applyVocals(UserLabelFix fix) {
    hasVocals = vocalsAfterFix(hasVocals, fix);
    if (isInstrumentalFix(fix)) languageCode = null;
  }
}

/// True for a vocals fix that makes the song instrumental ("Instrumental",
/// "Not sung" or "don't tag"); such a fix also takes the language away.
bool isInstrumentalFix(UserLabelFix fix) =>
    fix.field == LabelField.vocals &&
    (fix.action == LabelFixAction.clear ||
        (fix.action == LabelFixAction.set && fix.value == VocalsValue.instrumental) ||
        (fix.action == LabelFixAction.remove && fix.value == VocalsValue.voice));

/// Whether a song has singing after one vocals [fix].
bool vocalsAfterFix(bool hasVocals, UserLabelFix fix) {
  if (isInstrumentalFix(fix)) return false;
  final isSungFix =
      fix.field == LabelField.vocals &&
      fix.action == LabelFixAction.set &&
      fix.value == VocalsValue.voice;
  return isSungFix || hasVocals;
}

/// The songs with singing after the user's vocals fixes in [fixes] order (oldest first, so the
/// latest fix wins).
Set<int> singingSongIds(List<SongLabelGuesses> songs, List<UserLabelFix> fixes) {
  final hasVocalsById = {for (final song in songs) song.songId: song.hasVocals};
  for (final fix in fixes) {
    final hasVocals = hasVocalsById[fix.songId];
    if (hasVocals != null) hasVocalsById[fix.songId!] = vocalsAfterFix(hasVocals, fix);
  }
  return {
    for (final MapEntry(key: songId, value: hasVocals) in hasVocalsById.entries)
      if (hasVocals) songId,
  };
}

/// One count per short style name; each song counts once even when it has
/// the name under two groups. [hidden] holds the hidden styles' [styleIdentity].
List<LabelCount> _mergedStyleCounts(Map<int, Set<String>> stylesBySongId, Set<String> hidden) {
  final songIdsByShortName = <String, Set<int>>{};
  final fullLabelsByShortName = <String, Set<String>>{};
  for (final MapEntry(key: songId, value: styles) in stylesBySongId.entries) {
    for (final style in styles) {
      final shortName = styleIdentity(style);
      (songIdsByShortName[shortName] ??= {}).add(songId);
      (fullLabelsByShortName[shortName] ??= {}).add(style);
    }
  }
  final counts = <LabelCount>[
    for (final MapEntry(key: shortName, value: fullLabels) in fullLabelsByShortName.entries)
      if (!hidden.contains(shortName))
        LabelCount(
          LabelKind.style,
          (fullLabels.toList()..sort()).first,
          songIdsByShortName[shortName]!.length,
        ),
  ];
  return counts..sort(_byCountThenLabel);
}

List<LabelCount> _counts(LabelKind kind, Iterable<String> labels, Set<String> hidden) {
  final counts = <String, int>{};
  for (final label in labels) {
    if (!hidden.contains(label)) counts[label] = (counts[label] ?? 0) + 1;
  }
  return [for (final entry in counts.entries) LabelCount(kind, entry.key, entry.value)]
    ..sort(_byCountThenLabel);
}

int _byCountThenLabel(LabelCount a, LabelCount b) {
  final byCount = b.songCount.compareTo(a.songCount);
  return byCount != 0 ? byCount : a.label.compareTo(b.label);
}

/// Separator between the style group and the style in Discogs labels.
const String styleGroupSeparator = '---';

/// The genre of a style as the AI names it: "Pop" for "Pop---K-pop"; null when the label has none.
/// Show it with `genreName`.
String? styleGroupName(String styleLabel) {
  final at = styleLabel.indexOf(styleGroupSeparator);
  return at <= 0 ? null : styleLabel.substring(0, at);
}

/// "Soundtrack" for "Stage & Screen---Soundtrack".
String shortStyleName(String styleLabel) {
  final name = spelledStyleName(styleLabel);
  return _otherSpellings[name] ?? name;
}

/// [shortStyleName] as the label itself spells it.
String spelledStyleName(String styleLabel) {
  final at = styleLabel.lastIndexOf(styleGroupSeparator);
  return at < 0 ? styleLabel : styleLabel.substring(at + styleGroupSeparator.length);
}

/// One style that the AI spells in two ways: "Latin---Bossanova" and "Jazz---Bossa Nova".
const _otherSpellings = {'Bossanova': 'Bossa Nova'};

final RegExp _styleWord = RegExp(r'[^\s/-]+');

/// Words that the labels write in a way of their own: "Drum n Bass", "Rock & Roll", "Ragga HipHop",
/// "RnB/Swing", "Nueva Cancion".
const _styleWordsWritten = {
  'n': 'and',
  '&': 'and',
  'HipHop': 'hip-hop',
  'RnB': 'R&B',
  'Cancion': 'canción',
};

/// The names of places, people and languages that a label has after its first word. The first word
/// needs none: it always keeps its capital ("Italo-disco", "Goa trance").
const _namesInStyles = {'Cuban'};

/// [shortStyleName] as the user reads it, in sentence case: "Indie pop" for "Pop---Indie Pop",
/// "Rock and roll" for "Rock---Rock & Roll". Names and abbreviations keep their capitals
/// ("Afro-Cuban", "Hi NRG"). Only to show: compare and store the label or [shortStyleName].
String shownStyleName(String styleLabel) =>
    shortStyleName(styleLabel).replaceAllMapped(_styleWord, (match) {
      final word = match[0]!;
      if (_styleWordsWritten[word] case final written?) return written;
      final isAbbreviation = word == word.toUpperCase();
      final keepsCapital = match.start == 0 || isAbbreviation || _namesInStyles.contains(word);
      return keepsCapital ? word : word.toLowerCase();
    });

/// What makes two stored style labels one style for the user: the short name. The AI has 17 styles
/// under two groups ("Electronic---Disco", "Funk / Soul---Disco"); the user sees one "Disco".
/// Fixes, pins and smart rules store full labels, so compare them with this, [isSameStyle] or
/// [labelIdentity], never with `==`. A whole family ("Electronic---") is only itself.
String styleIdentity(String styleLabel) =>
    styleFamilyName(styleLabel) == null ? shortStyleName(styleLabel) : styleLabel;

bool isSameStyle(String a, String b) => styleIdentity(a) == styleIdentity(b);

/// [styleIdentity] for a style; the other kinds have one stored label each.
String labelIdentity(LabelKind kind, String label) =>
    kind == LabelKind.style ? styleIdentity(label) : label;

/// The stored smart playlist value for a whole style family ("Electronic---"): every style of
/// that group. Made only from old "Sound is electronic" rules; the rule sheet offers single styles.
String styleFamilyValue(String group) => '$group$styleGroupSeparator';

/// "Electronic" for "Electronic---"; null for a single style.
String? styleFamilyName(String value) => value.endsWith(styleGroupSeparator)
    ? value.substring(0, value.length - styleGroupSeparator.length)
    : null;

/// The name shown for a label: the style in sentence case ([shownStyleName]), or the language name.
/// Mood and Instrument names are translated, so only the UI words them
/// (ARB `moodName` / `instrumentTagName`).
String labelDisplayName(LabelKind kind, String label) => switch (kind) {
  LabelKind.style => shownStyleName(label),
  LabelKind.language => whisperLanguageName(label),
  LabelKind.mood || LabelKind.instrument => throw ArgumentError(
    'Mood and Instrument labels are worded in the UI, not by '
    'labelDisplayName ($kind "$label").',
  ),
};

/// The [TagFamily] of a Mood or Instrument label kind; null for styles and
/// languages.
TagFamily? tagFamilyOf(LabelKind kind) => switch (kind) {
  LabelKind.style || LabelKind.language => null,
  LabelKind.mood => TagFamily.mood,
  LabelKind.instrument => TagFamily.instrument,
};
