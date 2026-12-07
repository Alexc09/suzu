import 'package:flutter/foundation.dart';
import 'package:music_player/data/logic/song_facts.dart';
import 'package:music_player/data/logic/mood_instrument_tags.dart';
import 'package:music_player/data/repositories/favourites_repository.dart' show maxStars;

export 'package:music_player/data/logic/song_facts.dart' show SongFacts, SongMood;
export 'package:music_player/data/logic/mood_instrument_tags.dart' show InstrumentTag;

/// The most stars the Rating filter can ask for.
const int filterMaxStars = maxStars;

/// Voice choices in the Filter sheet.
enum SongVoice { vocals, instrumental }

/// A song's voice after the user's fixes, as the Filter sheet shows it.
SongVoice voiceOf(SongFacts facts) => facts.hasVocals ? SongVoice.vocals : SongVoice.instrumental;

/// Tempo range in whole BPM, both ends included.
@immutable
class BpmRange {
  const BpmRange(this.low, this.high);
  final int low;
  final int high;

  bool contains(int bpm) => bpm >= low && bpm <= high;

  @override
  bool operator ==(Object other) => other is BpmRange && other.low == low && other.high == high;

  @override
  int get hashCode => Object.hash(low, high);
}

/// The groups of the Filter sheet, in its order. All but [rating] use the AI's tags.
enum FilterGroup { rating, style, language, voice, mood, instrument, tempo }

/// What the user picked in the Filter sheet. Not saved: it resets when the
/// app closes (spec §6.22).
@immutable
class FilterSelection {
  const FilterSelection({
    this.minStars,
    this.styles = const {},
    this.languages = const {},
    this.voices = const {},
    this.moods = const {},
    this.instruments = const {},
    this.bpm,
  });

  static const FilterSelection none = FilterSelection();

  /// "4 stars or more": at least this many stars (1 to 5); null is any rating, also none.
  final int? minStars;
  final Set<String> styles;
  final Set<String> languages;
  final Set<SongVoice> voices;

  /// Moods and Instrument tags after the user's fixes; a song can have
  /// several, and matches when it has any picked one.
  final Set<SongMood> moods;
  final Set<InstrumentTag> instruments;
  final BpmRange? bpm;

  /// How many picks are on (the rating and a tempo range count as one each).
  int get pickCount =>
      (minStars == null ? 0 : 1) +
      styles.length +
      languages.length +
      voices.length +
      moods.length +
      instruments.length +
      (bpm == null ? 0 : 1);

  bool get isEmpty => pickCount == 0;

  /// Something other than the rating is picked, which needs the AI's tags.
  bool get needsTags => pickCount > (minStars == null ? 0 : 1);

  /// What still applies without the AI's tags (AI features off, or no song analysed yet).
  FilterSelection get withoutTags => needsTags ? FilterSelection(minStars: minStars) : this;

  FilterSelection copyWith({
    int? Function()? minStars,
    Set<String>? styles,
    Set<String>? languages,
    Set<SongVoice>? voices,
    Set<SongMood>? moods,
    Set<InstrumentTag>? instruments,
    BpmRange? Function()? bpm,
  }) => FilterSelection(
    minStars: minStars == null ? this.minStars : minStars(),
    styles: styles ?? this.styles,
    languages: languages ?? this.languages,
    voices: voices ?? this.voices,
    moods: moods ?? this.moods,
    instruments: instruments ?? this.instruments,
    bpm: bpm == null ? this.bpm : bpm(),
  );

  /// Picks "[stars] stars or more"; the star that is already picked clears the rating.
  FilterSelection tapStar(int stars) => copyWith(minStars: () => stars == minStars ? null : stars);
  FilterSelection toggleStyle(String label) => copyWith(styles: _toggle(styles, label));
  FilterSelection toggleLanguage(String code) => copyWith(languages: _toggle(languages, code));
  FilterSelection toggleVoice(SongVoice voice) => copyWith(voices: _toggle(voices, voice));
  FilterSelection toggleMood(SongMood mood) => copyWith(moods: _toggle(moods, mood));
  FilterSelection toggleInstrument(InstrumentTag tag) =>
      copyWith(instruments: _toggle(instruments, tag));

  @override
  bool operator ==(Object other) =>
      other is FilterSelection &&
      other.minStars == minStars &&
      setEquals(other.styles, styles) &&
      setEquals(other.languages, languages) &&
      setEquals(other.voices, voices) &&
      setEquals(other.moods, moods) &&
      setEquals(other.instruments, instruments) &&
      other.bpm == bpm;

  @override
  int get hashCode => Object.hash(
    minStars,
    Object.hashAllUnordered(styles),
    Object.hashAllUnordered(languages),
    Object.hashAllUnordered(voices),
    Object.hashAllUnordered(moods),
    Object.hashAllUnordered(instruments),
    bpm,
  );
}

Set<T> _toggle<T>(Set<T> values, T value) =>
    values.contains(value) ? ({...values}..remove(value)) : {...values, value};

/// Whether a song with [tags] and [stars] (null: not rated) passes every group of [selection],
/// leaving out [skip] (used for the live chip counts). Songs with no tags (not analysed) pass
/// only while nothing but a rating is asked for.
bool passesFilter(SongFacts? tags, int? stars, FilterSelection selection, {FilterGroup? skip}) {
  final minStars = selection.minStars;
  if (skip != FilterGroup.rating && minStars != null && (stars == null || stars < minStars)) {
    return false;
  }
  if (tags == null) return !selection.needsTags;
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
      !selection.moods.any(tags.moods.contains)) {
    return false;
  }
  if (skip != FilterGroup.instrument &&
      selection.instruments.isNotEmpty &&
      !selection.instruments.any(tags.instruments.contains)) {
    return false;
  }
  final range = selection.bpm;
  if (skip != FilterGroup.tempo && range != null) {
    final bpm = tags.bpm;
    if (bpm == null || !range.contains(bpm)) return false;
  }
  return true;
}

/// Live counts for the Filter sheet: each chip says how many songs would
/// match if it were added, counted against all other groups (spec §6.22).
@immutable
class FilterCounts {
  const FilterCounts({
    required this.matchCount,
    required this.hasRatedSongs,
    required this.starCounts,
    required this.styleCounts,
    required this.languageCounts,
    required this.voiceCounts,
    required this.moodCounts,
    required this.instrumentCounts,
  });

  /// Songs that pass the whole selection.
  final int matchCount;

  /// Any song has stars, whatever else is picked.
  final bool hasRatedSongs;

  /// Songs with "n stars or more", by n (1 to 5).
  final Map<int, int> starCounts;
  final Map<String, int> styleCounts;
  final Map<String, int> languageCounts;
  final Map<SongVoice, int> voiceCounts;
  final Map<SongMood, int> moodCounts;
  final Map<InstrumentTag, int> instrumentCounts;
}

/// Counts over [songIds]: every song in the library, also those without tags.
FilterCounts countFilterChips({
  required Iterable<int> songIds,
  required Map<int, SongFacts> tagsBySongId,
  required Map<int, int> starsBySongId,
  required FilterSelection selection,
}) {
  final starCounts = {for (var n = 1; n <= filterMaxStars; n++) n: 0};
  var hasRatedSongs = false;
  final styleCounts = <String, int>{};
  final languageCounts = <String, int>{};
  final voiceCounts = {for (final v in SongVoice.values) v: 0};
  final moodCounts = {for (final m in SongMood.values) m: 0};
  final instrumentCounts = {for (final t in InstrumentTag.values) t: 0};
  var matchCount = 0;
  for (final songId in songIds) {
    final tags = tagsBySongId[songId];
    final stars = starsBySongId[songId];
    bool passes({FilterGroup? skip}) => passesFilter(tags, stars, selection, skip: skip);
    if (passes()) matchCount++;
    if (stars != null) {
      hasRatedSongs = true;
      if (passes(skip: FilterGroup.rating)) {
        for (var n = 1; n <= stars; n++) {
          starCounts[n] = starCounts[n]! + 1;
        }
      }
    }
    if (tags == null) continue;
    if (passes(skip: FilterGroup.style)) {
      for (final style in tags.styles) {
        styleCounts[style] = (styleCounts[style] ?? 0) + 1;
      }
    }
    final language = tags.languageCode;
    if (language != null && passes(skip: FilterGroup.language)) {
      languageCounts[language] = (languageCounts[language] ?? 0) + 1;
    }
    if (passes(skip: FilterGroup.voice)) {
      final voice = voiceOf(tags);
      voiceCounts[voice] = voiceCounts[voice]! + 1;
    }
    if (passes(skip: FilterGroup.mood)) {
      for (final mood in tags.moods) {
        moodCounts[mood] = moodCounts[mood]! + 1;
      }
    }
    if (passes(skip: FilterGroup.instrument)) {
      for (final tag in tags.instruments) {
        instrumentCounts[tag] = instrumentCounts[tag]! + 1;
      }
    }
  }
  return FilterCounts(
    matchCount: matchCount,
    hasRatedSongs: hasRatedSongs,
    starCounts: starCounts,
    styleCounts: styleCounts,
    languageCounts: languageCounts,
    voiceCounts: voiceCounts,
    moodCounts: moodCounts,
    instrumentCounts: instrumentCounts,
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
