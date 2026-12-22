import '../chords/library_progressions.dart';
import 'package:flutter/foundation.dart';

import '../queries/library_song.dart';
import '../repositories/favourites_repository.dart' show maxStars;
import 'labels.dart' show isSameStyle, shortStyleName;
import 'mood_instrument_tags.dart';
import 'song_facts.dart';
import 'text_fold.dart';

export '../queries/library_song.dart';
export 'mood_instrument_tags.dart' show InstrumentTag;
export 'song_facts.dart' show SongFacts, SongMood;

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

/// One "Date added" choice: the songs added in [year], or in it and every year before
/// ([andOlder]).
@immutable
class AddedYear {
  const AddedYear(this.year, {this.andOlder = false});
  final int year;
  final bool andOlder;

  bool contains(int yearAdded) => andOlder ? yearAdded <= year : yearAdded == year;

  @override
  bool operator ==(Object other) =>
      other is AddedYear && other.year == year && other.andOlder == andOlder;

  @override
  int get hashCode => Object.hash(year, andOlder);
}

/// The groups of the Filter sheet whose picks have a live count, in its order. [added], [rating]
/// and [progression] need no AI tags.
enum FilterGroup { added, rating, style, language, voice, mood, instrument, tempo, progression }

/// What the user picked in the Filter sheet. Not saved: Library's resets when the app closes
/// (spec §6.22), a playlist's when the playlist is left.
@immutable
class FilterSelection {
  const FilterSelection({
    this.name = '',
    this.addedYears = const {},
    this.minStars,
    this.styles = const {},
    this.languages = const {},
    this.voices = const {},
    this.moods = const {},
    this.instruments = const {},
    this.bpm,
    this.progressions = const {},
  });

  static const FilterSelection none = FilterSelection();

  /// As typed: the title or the artist contains it. Blank is any name.
  final String name;
  final Set<AddedYear> addedYears;

  /// "4 stars or more": at least this many stars (1 to 5); null is any rating, also none.
  final int? minStars;

  /// Short style names ("K-pop"): a style under two groups is one pick.
  final Set<String> styles;
  final Set<String> languages;
  final Set<SongVoice> voices;

  /// Moods and Instrument tags after the user's fixes; a song can have
  /// several, and matches when it has any picked one.
  final Set<SongMood> moods;
  final Set<InstrumentTag> instruments;
  final BpmRange? bpm;

  /// The names' ids of chord progressions; a song matches when it has any picked one.
  final Set<String> progressions;

  bool get hasName => name.trim().isNotEmpty;

  /// The picks that need no AI tags.
  int get _ownPickCount =>
      (hasName ? 1 : 0) + addedYears.length + (minStars == null ? 0 : 1) + progressions.length;

  /// How many picks are on (the name, the rating and a tempo range count as one each).
  int get pickCount =>
      _ownPickCount +
      styles.length +
      languages.length +
      voices.length +
      moods.length +
      instruments.length +
      (bpm == null ? 0 : 1);

  bool get isEmpty => pickCount == 0;

  /// Something is picked that needs the AI's tags.
  bool get needsTags => pickCount > _ownPickCount;

  /// What still applies without the AI's tags (AI features off, or no song analysed yet).
  FilterSelection get withoutTags => needsTags
      ? FilterSelection(
          name: name,
          addedYears: addedYears,
          minStars: minStars,
          progressions: progressions,
        )
      : this;

  FilterSelection copyWith({
    String? name,
    Set<AddedYear>? addedYears,
    int? Function()? minStars,
    Set<String>? styles,
    Set<String>? languages,
    Set<SongVoice>? voices,
    Set<SongMood>? moods,
    Set<InstrumentTag>? instruments,
    BpmRange? Function()? bpm,
    Set<String>? progressions,
  }) => FilterSelection(
    name: name ?? this.name,
    addedYears: addedYears ?? this.addedYears,
    minStars: minStars == null ? this.minStars : minStars(),
    styles: styles ?? this.styles,
    languages: languages ?? this.languages,
    voices: voices ?? this.voices,
    moods: moods ?? this.moods,
    instruments: instruments ?? this.instruments,
    bpm: bpm == null ? this.bpm : bpm(),
    progressions: progressions ?? this.progressions,
  );

  FilterSelection toggleAddedYear(AddedYear year) =>
      copyWith(addedYears: _toggle(addedYears, year));

  /// Picks "[stars] stars or more"; the star that is already picked clears the rating.
  FilterSelection tapStar(int stars) => copyWith(minStars: () => stars == minStars ? null : stars);
  FilterSelection toggleStyle(String label) =>
      copyWith(styles: _toggle(styles, shortStyleName(label)));
  FilterSelection toggleLanguage(String code) => copyWith(languages: _toggle(languages, code));
  FilterSelection toggleVoice(SongVoice voice) => copyWith(voices: _toggle(voices, voice));
  FilterSelection toggleMood(SongMood mood) => copyWith(moods: _toggle(moods, mood));
  FilterSelection toggleInstrument(InstrumentTag tag) =>
      copyWith(instruments: _toggle(instruments, tag));
  FilterSelection toggleProgression(String name) =>
      copyWith(progressions: _toggle(progressions, name));

  @override
  bool operator ==(Object other) =>
      other is FilterSelection &&
      other.name == name &&
      setEquals(other.addedYears, addedYears) &&
      other.minStars == minStars &&
      setEquals(other.styles, styles) &&
      setEquals(other.languages, languages) &&
      setEquals(other.voices, voices) &&
      setEquals(other.moods, moods) &&
      setEquals(other.instruments, instruments) &&
      other.bpm == bpm &&
      setEquals(other.progressions, progressions);

  @override
  int get hashCode => Object.hash(
    name,
    Object.hashAllUnordered(addedYears),
    minStars,
    Object.hashAllUnordered(styles),
    Object.hashAllUnordered(languages),
    Object.hashAllUnordered(voices),
    Object.hashAllUnordered(moods),
    Object.hashAllUnordered(instruments),
    bpm,
    Object.hashAllUnordered(progressions),
  );
}

Set<T> _toggle<T>(Set<T> values, T value) =>
    values.contains(value) ? ({...values}..remove(value)) : {...values, value};

/// The year [song]'s file came onto the phone, in the phone's time zone; null when unknown.
int? yearAddedOf(LibrarySong song) => song.dateAddedSec <= 0
    ? null
    : DateTime.fromMillisecondsSinceEpoch(song.dateAddedSec * Duration.millisecondsPerSecond).year;

/// More years than this, and the oldest ones share one chip.
const int _maxAddedYearChips = 6;

/// The "Date added" choices: each year that has [songs], newest first.
List<AddedYear> addedYearChoices(Iterable<LibrarySong> songs) {
  final years = {for (final song in songs) ?yearAddedOf(song)}.toList()
    ..sort((a, b) => b.compareTo(a));
  if (years.length <= _maxAddedYearChips) return [for (final year in years) AddedYear(year)];
  return [
    for (final year in years.take(_maxAddedYearChips - 1)) AddedYear(year),
    AddedYear(years[_maxAddedYearChips - 1], andOlder: true),
  ];
}

/// Whether [song]'s title or artist contains [name]; case and accents don't matter.
bool matchesName(LibrarySong song, String name) {
  final wanted = foldForSearch(name.trim());
  return foldForSearch(song.title).contains(wanted) || foldForSearch(song.artist).contains(wanted);
}

/// Whether [song] with [tags], [stars] (null: not rated) and chord [progressions] (null: no chords)
/// passes the whole [selection]. Songs with no tags (not analysed) pass only while nothing is asked
/// for that needs them.
bool passesFilter(
  LibrarySong song,
  SongFacts? tags,
  int? stars,
  FilterSelection selection, {
  Set<String>? progressions,
}) =>
    _passesGroups(song, tags, stars, progressions, selection) &&
    (!selection.hasName || matchesName(song, selection.name));

/// [passesFilter] without the name, leaving out [skip] (used for the live chip counts).
bool _passesGroups(
  LibrarySong song,
  SongFacts? tags,
  int? stars,
  Set<String>? progressions,
  FilterSelection selection, {
  FilterGroup? skip,
}) {
  if (skip != FilterGroup.added && selection.addedYears.isNotEmpty) {
    final yearAdded = yearAddedOf(song);
    if (yearAdded == null || !selection.addedYears.any((year) => year.contains(yearAdded))) {
      return false;
    }
  }
  final minStars = selection.minStars;
  if (skip != FilterGroup.rating && minStars != null && (stars == null || stars < minStars)) {
    return false;
  }
  if (skip != FilterGroup.progression &&
      selection.progressions.isNotEmpty &&
      !(progressions ?? const {}).any(selection.progressions.contains)) {
    return false;
  }
  if (tags == null) return !selection.needsTags;
  if (skip != FilterGroup.style &&
      selection.styles.isNotEmpty &&
      !selection.styles.any((picked) => tags.styles.any((style) => isSameStyle(style, picked)))) {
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
    required this.addedCounts,
    required this.hasRatedSongs,
    required this.starCounts,
    required this.stylesInList,
    required this.styleCounts,
    required this.languagesInList,
    required this.languageCounts,
    required this.voiceCounts,
    required this.moodCounts,
    required this.instrumentCounts,
    required this.songsWithChordsCount,
    required this.progressionCounts,
  });

  /// Songs that pass the whole selection.
  final int matchCount;

  /// By choice, in [addedYearChoices]' order.
  final Map<AddedYear, int> addedCounts;

  /// Any song has stars, whatever else is picked.
  final bool hasRatedSongs;

  /// Songs with "n stars or more", by n (1 to 5).
  final Map<int, int> starCounts;

  /// The short name of every style any song of the list has, whatever else is picked.
  final Set<String> stylesInList;

  /// By short style name.
  final Map<String, int> styleCounts;

  /// Every language any song of the list is sung in, whatever else is picked.
  final Set<String> languagesInList;
  final Map<String, int> languageCounts;
  final Map<SongVoice, int> voiceCounts;
  final Map<SongMood, int> moodCounts;
  final Map<InstrumentTag, int> instrumentCounts;

  /// The songs of the list that have chords, whatever else is picked.
  final int songsWithChordsCount;

  /// By every named progression a song of the list has, whatever else is picked.
  final Map<String, int> progressionCounts;
}

/// Counts over [songs]: every song of the list, also those without tags.
FilterCounts countFilterChips({
  required List<LibrarySong> songs,
  required Map<int, SongFacts> tagsBySongId,
  required Map<int, int> starsBySongId,
  required FilterSelection selection,
  LibraryProgressions progressions = LibraryProgressions.none,
}) {
  final addedCounts = {for (final choice in addedYearChoices(songs)) choice: 0};
  final starCounts = {for (var n = 1; n <= filterMaxStars; n++) n: 0};
  var hasRatedSongs = false;
  final stylesInList = <String>{};
  final languagesInList = <String>{};
  final styleCounts = <String, int>{};
  final languageCounts = <String, int>{};
  final voiceCounts = {for (final v in SongVoice.values) v: 0};
  final moodCounts = {for (final m in SongMood.values) m: 0};
  final instrumentCounts = {for (final t in InstrumentTag.values) t: 0};
  var songsWithChordsCount = 0;
  final progressionCounts = <String, int>{};
  var matchCount = 0;
  for (final song in songs) {
    final tags = tagsBySongId[song.id];
    final stars = starsBySongId[song.id];
    final names = progressions.namesBySongId[song.id];
    final styles = {for (final style in tags?.styles ?? const <String>{}) shortStyleName(style)};
    if (stars != null) hasRatedSongs = true;
    if (progressions.hasChords(song.id)) songsWithChordsCount++;
    if (names != null) {
      for (final name in names) {
        progressionCounts.putIfAbsent(name, () => 0);
      }
    }
    if (tags != null) {
      stylesInList.addAll(styles);
      if (tags.languageCode case final language?) languagesInList.add(language);
    }
    if (selection.hasName && !matchesName(song, selection.name)) continue;
    bool passes({FilterGroup? skip}) =>
        _passesGroups(song, tags, stars, names, selection, skip: skip);
    if (passes()) matchCount++;
    final yearAdded = yearAddedOf(song);
    if (yearAdded != null && passes(skip: FilterGroup.added)) {
      final choice = addedCounts.keys.firstWhere((year) => year.contains(yearAdded));
      addedCounts[choice] = addedCounts[choice]! + 1;
    }
    if (stars != null) {
      if (passes(skip: FilterGroup.rating)) {
        for (var n = 1; n <= stars; n++) {
          starCounts[n] = starCounts[n]! + 1;
        }
      }
    }
    if (names != null && passes(skip: FilterGroup.progression)) {
      for (final name in names) {
        progressionCounts[name] = progressionCounts[name]! + 1;
      }
    }
    if (tags == null) continue;
    if (passes(skip: FilterGroup.style)) {
      for (final style in styles) {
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
    addedCounts: addedCounts,
    hasRatedSongs: hasRatedSongs,
    starCounts: starCounts,
    stylesInList: stylesInList,
    styleCounts: styleCounts,
    languagesInList: languagesInList,
    languageCounts: languageCounts,
    voiceCounts: voiceCounts,
    moodCounts: moodCounts,
    instrumentCounts: instrumentCounts,
    songsWithChordsCount: songsWithChordsCount,
    progressionCounts: progressionCounts,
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
