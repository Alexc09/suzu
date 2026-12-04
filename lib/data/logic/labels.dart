import '../config/tuning.dart';
import '../database/enums.dart';
import 'whisper_languages.dart';

/// The AI's label guesses for one song.
class SongLabelGuesses {
  const SongLabelGuesses({
    required this.songId,
    required this.styles,
    required this.styleScores,
    required this.hasVocals,
    required this.languageCode,
    required this.languageProbability,
  });

  final int songId;

  /// Style guesses, best first ("Pop---K-pop"); [styleScores] matches by index.
  final List<String> styles;
  final List<double> styleScores;
  final bool hasVocals;
  final String? languageCode;
  final double? languageProbability;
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
  });

  final Map<int, Set<String>> stylesBySongId;

  /// Only songs that show a language.
  final Map<int, String> languageBySongId;

  /// Most songs first, ties by label; hidden labels left out.
  final List<LabelCount> styleCounts;
  final List<LabelCount> languageCounts;

  List<int> songIdsWithStyle(String style) => [
        for (final entry in stylesBySongId.entries)
          if (entry.value.contains(style)) entry.key,
      ]..sort();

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
/// - Fixes: "Not X" removes, "pick the right value" adds (style) or replaces
///   (language), "don't tag" clears, "Instrumental" also clears the
///   language, and "Hide this label" leaves the label out of the counts.
LibraryLabels computeLibraryLabels(List<SongLabelGuesses> songs,
    List<UserLabelFix> fixes, LabelTuning tuning) {
  final fixesBySong = <int, List<UserLabelFix>>{};
  final hiddenStyles = <String>{};
  final hiddenLanguages = <String>{};
  for (final fix in fixes) {
    if (fix.action == LabelFixAction.hide) {
      final value = fix.value;
      if (value == null) continue; // A hide without a label hides nothing.
      if (fix.field == LabelField.style) hiddenStyles.add(value);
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
    styleCounts: _counts(LabelKind.style,
        stylesBySongId.values.expand((styles) => styles), hiddenStyles),
    languageCounts: _counts(
        LabelKind.language, languageBySongId.values, hiddenLanguages),
  );
}

class _SongLabelState {
  _SongLabelState(this.styles, this.hasVocals, this.languageCode);

  factory _SongLabelState.fromGuesses(
      SongLabelGuesses song, LabelTuning tuning) {
    final styles = <String>{
      for (var i = 0;
          i < song.styles.length && i < tuning.styleTopGuesses;
          i++)
        if (song.styleScores[i] >= tuning.styleMinScore) song.styles[i],
    };
    final isConfident =
        (song.languageProbability ?? 0) >= tuning.languageMinConfidence;
    return _SongLabelState(styles, song.hasVocals,
        song.hasVocals && isConfident ? song.languageCode : null);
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
      case LabelField.mood || LabelField.bpm || LabelField.key:
        break; // These fields carry no Styles-tab label.
    }
  }

  void _applyStyle(UserLabelFix fix) {
    final value = fix.value;
    switch (fix.action) {
      case LabelFixAction.remove:
        if (value != null) styles.remove(value);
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
    final isInstrumental = fix.action == LabelFixAction.clear ||
        (fix.action == LabelFixAction.set &&
            fix.value == VocalsValue.instrumental) ||
        (fix.action == LabelFixAction.remove && fix.value == VocalsValue.voice);
    if (isInstrumental) {
      hasVocals = false;
      languageCode = null;
    } else if (fix.action == LabelFixAction.set &&
        fix.value == VocalsValue.voice) {
      hasVocals = true;
    }
  }
}

List<LabelCount> _counts(
    LabelKind kind, Iterable<String> labels, Set<String> hidden) {
  final counts = <String, int>{};
  for (final label in labels) {
    if (!hidden.contains(label)) counts[label] = (counts[label] ?? 0) + 1;
  }
  return [
    for (final entry in counts.entries) LabelCount(kind, entry.key, entry.value),
  ]..sort((a, b) {
      final byCount = b.songCount.compareTo(a.songCount);
      return byCount != 0 ? byCount : a.label.compareTo(b.label);
    });
}

/// Separator between the style group and the style in Discogs labels.
const String _styleGroupSeparator = '---';

/// "Soundtrack" for "Stage & Screen---Soundtrack".
String shortStyleName(String styleLabel) {
  final at = styleLabel.lastIndexOf(_styleGroupSeparator);
  return at < 0
      ? styleLabel
      : styleLabel.substring(at + _styleGroupSeparator.length);
}

/// The name shown for a label: the short style name, or the language name.
String labelDisplayName(LabelKind kind, String label) => switch (kind) {
      LabelKind.style => shortStyleName(label),
      LabelKind.language => whisperLanguageName(label),
    };
