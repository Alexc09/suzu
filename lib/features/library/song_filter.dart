import 'package:flutter/foundation.dart';
import 'package:music_player/data/logic/song_facts.dart';

export 'package:music_player/data/logic/song_facts.dart'
    show SongFacts, SongMood;

/// Voice choices in the Filter sheet.
enum SongVoice { vocals, instrumental }

/// A song's voice after the user's fixes, as the Filter sheet shows it.
SongVoice voiceOf(SongFacts facts) =>
    facts.hasVocals ? SongVoice.vocals : SongVoice.instrumental;

/// Tempo range in whole BPM, both ends included.
@immutable
class BpmRange {
  const BpmRange(this.low, this.high);
  final int low;
  final int high;

  bool contains(int bpm) => bpm >= low && bpm <= high;

  @override
  bool operator ==(Object other) =>
      other is BpmRange && other.low == low && other.high == high;

  @override
  int get hashCode => Object.hash(low, high);
}

/// The groups of the Filter sheet. Tempo is separate because it is a range.
enum FilterGroup { style, language, voice, mood, tempo }

/// What the user picked in the Filter sheet. Not saved: it resets when the
/// app closes (spec §6.22).
@immutable
class FilterSelection {
  const FilterSelection({
    this.styles = const {},
    this.languages = const {},
    this.voices = const {},
    this.moods = const {},
    this.bpm,
  });

  static const FilterSelection none = FilterSelection();

  final Set<String> styles;
  final Set<String> languages;
  final Set<SongVoice> voices;
  final Set<SongMood> moods;
  final BpmRange? bpm;

  /// How many picks are on (a tempo range counts as one).
  int get pickCount =>
      styles.length +
      languages.length +
      voices.length +
      moods.length +
      (bpm == null ? 0 : 1);

  bool get isEmpty => pickCount == 0;

  FilterSelection copyWith({
    Set<String>? styles,
    Set<String>? languages,
    Set<SongVoice>? voices,
    Set<SongMood>? moods,
    BpmRange? Function()? bpm,
  }) => FilterSelection(
    styles: styles ?? this.styles,
    languages: languages ?? this.languages,
    voices: voices ?? this.voices,
    moods: moods ?? this.moods,
    bpm: bpm == null ? this.bpm : bpm(),
  );

  FilterSelection toggleStyle(String label) =>
      copyWith(styles: _toggle(styles, label));
  FilterSelection toggleLanguage(String code) =>
      copyWith(languages: _toggle(languages, code));
  FilterSelection toggleVoice(SongVoice voice) =>
      copyWith(voices: _toggle(voices, voice));
  FilterSelection toggleMood(SongMood mood) =>
      copyWith(moods: _toggle(moods, mood));

  @override
  bool operator ==(Object other) =>
      other is FilterSelection &&
      setEquals(other.styles, styles) &&
      setEquals(other.languages, languages) &&
      setEquals(other.voices, voices) &&
      setEquals(other.moods, moods) &&
      other.bpm == bpm;

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(styles),
    Object.hashAllUnordered(languages),
    Object.hashAllUnordered(voices),
    Object.hashAllUnordered(moods),
    bpm,
  );
}

Set<T> _toggle<T>(Set<T> values, T value) =>
    values.contains(value) ? ({...values}..remove(value)) : {...values, value};

/// Whether a song with [tags] passes every group of [selection], leaving out
/// [skip] (used for the live chip counts). Songs with no tags (not analysed)
/// never pass.
bool passesFilter(
  SongFacts? tags,
  FilterSelection selection, {
  FilterGroup? skip,
}) {
  if (tags == null) return false;
  if (skip != FilterGroup.style &&
      selection.styles.isNotEmpty &&
      !selection.styles.any(tags.styles.contains)) {
    return false;
  }
  if (skip != FilterGroup.language &&
      selection.languages.isNotEmpty &&
      !selection.languages.contains(tags.languageCode)) {
    return false;
  }
  if (skip != FilterGroup.voice &&
      selection.voices.isNotEmpty &&
      !selection.voices.contains(voiceOf(tags))) {
    return false;
  }
  if (skip != FilterGroup.mood &&
      selection.moods.isNotEmpty &&
      !selection.moods.contains(tags.mood)) {
    return false;
  }
  final range = selection.bpm;
  if (skip != FilterGroup.tempo && range != null) {
    final bpm = tags.bpm;
    if (bpm == null || !range.contains(bpm)) return false;
  }
  return true;
}

/// Songs of [songIds] that pass [selection], in the same order.
List<int> filterSongIds(
  List<int> songIds,
  Map<int, SongFacts> tagsBySongId,
  FilterSelection selection,
) => selection.isEmpty
    ? songIds
    : [
        for (final id in songIds)
          if (passesFilter(tagsBySongId[id], selection)) id,
      ];

/// Live counts for the Filter sheet: each chip says how many songs would
/// match if it were added, counted against all other groups (spec §6.22).
@immutable
class FilterCounts {
  const FilterCounts({
    required this.matchCount,
    required this.styleCounts,
    required this.languageCounts,
    required this.voiceCounts,
    required this.moodCounts,
  });

  /// Songs that pass the whole selection.
  final int matchCount;
  final Map<String, int> styleCounts;
  final Map<String, int> languageCounts;
  final Map<SongVoice, int> voiceCounts;
  final Map<SongMood, int> moodCounts;
}

FilterCounts countFilterChips(
  Map<int, SongFacts> tagsBySongId,
  FilterSelection selection,
) {
  final styleCounts = <String, int>{};
  final languageCounts = <String, int>{};
  final voiceCounts = {for (final v in SongVoice.values) v: 0};
  final moodCounts = {for (final m in SongMood.values) m: 0};
  var matchCount = 0;
  for (final tags in tagsBySongId.values) {
    if (passesFilter(tags, selection)) matchCount++;
    if (passesFilter(tags, selection, skip: FilterGroup.style)) {
      for (final style in tags.styles) {
        styleCounts[style] = (styleCounts[style] ?? 0) + 1;
      }
    }
    final language = tags.languageCode;
    if (language != null &&
        passesFilter(tags, selection, skip: FilterGroup.language)) {
      languageCounts[language] = (languageCounts[language] ?? 0) + 1;
    }
    if (passesFilter(tags, selection, skip: FilterGroup.voice)) {
      final voice = voiceOf(tags);
      voiceCounts[voice] = voiceCounts[voice]! + 1;
    }
    final mood = tags.mood;
    if (mood != null && passesFilter(tags, selection, skip: FilterGroup.mood)) {
      moodCounts[mood] = moodCounts[mood]! + 1;
    }
  }
  return FilterCounts(
    matchCount: matchCount,
    styleCounts: styleCounts,
    languageCounts: languageCounts,
    voiceCounts: voiceCounts,
    moodCounts: moodCounts,
  );
}

/// The lowest and highest tempo in the library; null when no song has one.
BpmRange? bpmBoundsOf(Iterable<SongFacts> allTags) {
  int? low;
  int? high;
  for (final tags in allTags) {
    final bpm = tags.bpm;
    if (bpm == null) continue;
    if (low == null || bpm < low) low = bpm;
    if (high == null || bpm > high) high = bpm;
  }
  return low == null ? null : BpmRange(low, high!);
}
