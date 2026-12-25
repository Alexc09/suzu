import 'package:flutter/foundation.dart';

import '../../core/format/artist_name.dart';
import '../chords/library_progressions.dart';
import '../queries/library_song.dart';
import 'labels.dart';
import 'smart_rules.dart';
import 'song_facts.dart';
import 'sort_text.dart';

/// Which songs a smart playlist holds (design `tonal-rules.js` "matching"). Pure, so it can run
/// in a background isolate; `SmartPlaylistRepository.loadLibrary` gathers the inputs.
///
/// - Every finished rule must match; unfinished rules are ignored. No finished rule: every song.
/// - Inside a rule any value is enough, unless it asks for all of them ([SmartRule.matchesAll]). "is not", "has no" and "is not in" match the songs that
///   have none of the values.
/// - A rule on AI tags only matches analysed songs (negative ones too).
/// - A rule on chord progressions only matches songs that have chords (negative ones too), and only
///   once their names are worked out. After a change of the user's own progressions the names from before
///   count until the new ones are there.
/// - A song with no value for a number rule (no BPM, no year, length not known) never matches it. Play counts
///   start at 0.
/// - AI tags are the ones after the user's fixes ([SongFacts]).

/// Everything the rules look at, from one load.
@immutable
class SmartLibrary {
  SmartLibrary({
    required List<LibrarySong> songs,
    required this.labels,
    required this.factsBySongId,
    this.favouriteSongIds = const {},
    this.starsBySongId = const {},
    this.playCountsBySongId = const {},
    this.progressions = LibraryProgressions.none,
  }) : songs = sortByTitle(songs);

  const SmartLibrary._sorted({
    required this.songs,
    required this.labels,
    required this.factsBySongId,
    required this.favouriteSongIds,
    required this.starsBySongId,
    required this.playCountsBySongId,
    required this.progressions,
  });

  SmartLibrary withProgressions(LibraryProgressions progressions) => SmartLibrary._sorted(
    songs: songs,
    labels: labels,
    factsBySongId: factsBySongId,
    favouriteSongIds: favouriteSongIds,
    starsBySongId: starsBySongId,
    playCountsBySongId: playCountsBySongId,
    progressions: progressions,
  );

  static final SmartLibrary empty = SmartLibrary(
    songs: const [],
    labels: const LibraryLabels(
      stylesBySongId: {},
      languageBySongId: {},
      styleCounts: [],
      languageCounts: [],
    ),
    factsBySongId: const {},
  );

  /// Present songs, by title (the Songs tab's title sort; ties by id). Matches keep this order.
  final List<LibrarySong> songs;

  /// The library's labels after the user's fixes (style counts with their merged short names).
  final LibraryLabels labels;

  /// Present analysed songs' AI tags after the user's fixes. A song missing here is not
  /// analysed.
  final Map<int, SongFacts> factsBySongId;
  final Set<int> favouriteSongIds;

  /// 1–5 stars; songs without a rating are missing.
  final Map<int, int> starsBySongId;

  /// All-time counted plays (the app's play rule); songs never played are missing.
  final Map<int, int> playCountsBySongId;

  /// Of the songs with chords.
  final LibraryProgressions progressions;

  /// "412 of 637 songs have a year in their tags" (the Year rule's hint).
  int get songsWithYearCount => songs.where((s) => _yearOf(s) != null).length;

  /// False until the first counted play ("No play history yet").
  bool get hasPlays => playCountsBySongId.isNotEmpty;
}

/// [songs] in the Songs tab's title order (ties by id).
List<LibrarySong> sortByTitle(List<LibrarySong> songs) {
  final keyed = [for (final song in songs) (sortText(song.title), song)];
  keyed.sort((a, b) {
    final byTitle = compareSortText(a.$1, b.$1);
    return byTitle != 0 ? byTitle : a.$2.id.compareTo(b.$2.id);
  });
  return [for (final (_, song) in keyed) song];
}

/// Tests one rule against songs. Build it once per rule and call [matches] per song; the Search
/// tab can use it for "songs matching one label".
class SmartRuleMatcher {
  SmartRuleMatcher(this.rule, this.library)
    : _wanted = _wantedOf(rule),
      _wantedStyles = rule.field == SmartField.style
          ? {
              for (final v in rule.values)
                if (styleFamilyName(v) == null) styleIdentity(v),
            }
          : const {},
      _wantedFamilies = rule.field == SmartField.style
          ? [
              for (final v in rule.values)
                if (styleFamilyName(v) != null) v,
            ]
          : const [],
      _ratings = rule.field == SmartField.rating
          ? [for (final v in rule.values) ?SmartRating.values.asNameMap()[v]]
          : const [],
      _hasUncountedOwn =
          rule.field == SmartField.progression &&
          rule.values.any(
            (id) => library.progressions.ownIds.contains(id) && !library.progressions.isCounted(id),
          );

  /// The values as [_hasAnyValue] looks for them.
  ///
  /// "Sad and Relaxed, all of these" asks for Sad: a song that is both shows only Sad ([aiMoods]).
  static Set<String> _wantedOf(SmartRule rule) {
    final wanted = {
      for (final value in rule.values)
        switch (rule.field) {
          SmartField.artist => smartArtistValue(value),
          SmartField.album => value.trim(),
          SmartField.folder => _folderPrefix(value),
          _ => value,
        },
    };
    if (rule.field == SmartField.mood && rule.matchesAll && wanted.contains(SongMood.sad.name)) {
      wanted.remove(SongMood.relaxed.name);
    }
    return wanted;
  }

  final SmartRule rule;
  final SmartLibrary library;
  final Set<String> _wanted;
  final Set<String> _wantedStyles;
  final List<String> _wantedFamilies;
  final List<SmartRating> _ratings;

  /// The user has just made one of the wanted progressions: the older names of a waiting song can't say
  /// that it does not have it.
  final bool _hasUncountedOwn;

  /// Whether [song] passes the rule. An unfinished rule matches every song.
  bool matches(LibrarySong song) {
    if (!rule.isReady) return true;
    final facts = library.factsBySongId[song.id];
    if (rule.field.ai && facts == null) return false;
    if (rule.field == SmartField.progression &&
        // "Is not" a progression that the user deleted would match every song with chords.
        (rule.values.every(library.progressions.isDeleted) ||
            !library.progressions.namesBySongId.containsKey(song.id) ||
            rule.op.isNegative &&
                _hasUncountedOwn &&
                library.progressions.waitingSongIds.contains(song.id))) {
      return false;
    }
    if (rule.field.kind == SmartValueKind.number) return _numberMatches(song, facts);
    final hit = _hasAnyValue(song, facts);
    return rule.op.isNegative ? !hit : hit;
  }

  bool _hasAnyValue(LibrarySong song, SongFacts? facts) {
    switch (rule.field) {
      case SmartField.style:
        return facts!.styles.any(
          (s) => _wantedStyles.contains(styleIdentity(s)) || _wantedFamilies.any(s.startsWith),
        );
      case SmartField.mood:
        final moods = {for (final mood in facts!.moods) mood.name};
        return rule.matchesAll ? moods.containsAll(_wanted) : _wanted.any(moods.contains);
      case SmartField.energy:
        return _wanted.contains(facts!.energyWord.name);
      case SmartField.instrument:
        return facts!.instruments.any((t) => _wanted.contains(t.name));
      case SmartField.key:
        return _wanted.contains(facts!.musicalKey);
      case SmartField.vocals:
        return _wanted.contains(facts!.hasVocals ? SmartYesNo.yes : SmartYesNo.no);
      case SmartField.language:
        return _wanted.contains(facts!.languageCode);
      case SmartField.artist:
        return _wanted.contains(smartArtistValue(song.artist));
      case SmartField.album:
        return _wanted.contains(song.album.trim());
      case SmartField.folder:
        return _withParents(_folderPrefix(song.relativePath)).any(_wanted.contains);
      case SmartField.progression:
        return library.progressions.namesBySongId[song.id]!.any(_wanted.contains);
      case SmartField.liked:
        final liked = library.favouriteSongIds.contains(song.id);
        return _wanted.contains(liked ? SmartYesNo.yes : SmartYesNo.no);
      case SmartField.rating:
        final stars = library.starsBySongId[song.id];
        return _ratings.any((r) => r.matches(stars));
      case SmartField.bpm || SmartField.year || SmartField.length || SmartField.plays:
        throw StateError('${rule.field} is a number rule');
    }
  }

  bool _numberMatches(LibrarySong song, SongFacts? facts) {
    final value = switch (rule.field) {
      SmartField.bpm => facts!.bpm,
      SmartField.year => _yearOf(song),
      SmartField.length => _lengthSecondsOf(song),
      SmartField.plays => library.playCountsBySongId[song.id] ?? 0,
      _ => throw StateError('${rule.field} is not a number rule'),
    };
    if (value == null) return false;
    final n = rule.number!;
    return switch (rule.op) {
      SmartOp.below || SmartOp.before || SmartOp.fewerThan || SmartOp.shorterThan => value < n,
      SmartOp.orMore || SmartOp.from => value >= n,
      SmartOp.moreThan || SmartOp.longerThan => value > n,
      SmartOp.between => _between(value, n, rule.secondNumber!),
      _ => false,
    };
  }
}

bool _between(int value, int a, int b) => value >= (a < b ? a : b) && value <= (a < b ? b : a);

/// Years of 0 or less are "no year", as on the Songs tab.
int? _yearOf(LibrarySong song) {
  final year = song.year;
  return year == null || year <= 0 ? null : year;
}

/// Whole seconds, cut off as the song's length is shown: a song that shows 3:00 is not longer than
/// 3:00. Null: not known (0, Android gave none).
int? _lengthSecondsOf(LibrarySong song) =>
    song.durationMs <= 0 ? null : song.durationMs ~/ Duration.millisecondsPerSecond;

/// A folder with exactly one "/" at the end, so "Music/K-Pop" does not take in
/// "Music/K-Pop Extra/".
String _folderPrefix(String folder) => folder.endsWith('/') ? folder : '$folder/';

/// "Music/", "Music/K-Pop/" and "Music/K-Pop/Live/" for the last of them.
Iterable<String> _withParents(String folder) sync* {
  for (var end = folder.indexOf('/'); end >= 0; end = folder.indexOf('/', end + 1)) {
    yield folder.substring(0, end + 1);
  }
}

/// Whether [song] passes one [rule] (the per-field matching, for reuse).
bool smartRuleMatches(SmartRule rule, LibrarySong song, SmartLibrary library) =>
    SmartRuleMatcher(rule, library).matches(song);

/// Song ids that pass one [rule], by title (Search: "songs matching one label").
List<int> songIdsMatchingSmartRule(SmartRule rule, SmartLibrary library) =>
    songIdsMatchingSmartRules([rule], library);

/// Song ids that pass every finished rule of [rules], by title. With no finished rule: every
/// song (the builder's "No rules yet, so all 637 songs match").
List<int> songIdsMatchingSmartRules(List<SmartRule> rules, SmartLibrary library) {
  final matchers = [
    for (final rule in rules)
      if (rule.isReady) SmartRuleMatcher(rule, library),
  ];
  return [
    for (final song in library.songs)
      if (matchers.every((m) => m.matches(song))) song.id,
  ];
}

/// Each smart playlist's song ids, by title.
Map<int, List<int>> songIdsOfSmartPlaylists(
  List<SmartPlaylist> playlists,
  SmartLibrary library,
) => {
  for (final playlist in playlists) playlist.id: songIdsMatchingSmartRules(playlist.rules, library),
};

/// A value a list or choice rule can pick, and how many songs have it.
@immutable
class SmartValueCount {
  const SmartValueCount(this.value, this.songCount);

  /// As stored in the rule (see [SmartRule]).
  final String value;
  final int songCount;

  @override
  bool operator ==(Object other) =>
      other is SmartValueCount && other.value == value && other.songCount == songCount;

  @override
  int get hashCode => Object.hash(value, songCount);

  @override
  String toString() => 'SmartValueCount($value, $songCount)';
}

/// The values the rule sheet lists for [field], with song counts. Choice fields keep their
/// fixed order (values no song has count 0). List fields hold only values some song has, most
/// songs first, then by value; styles are the merged short names of the Styles tab, languages
/// only songs where a language shows, empty artists and albums left out.
/// Number fields have no values. A style or language hidden by the user is offered only while it is
/// in [picked]: as in Search, hiding takes away the choice, and a saved rule on it keeps its songs.
/// Every value in [picked] of a list field is listed, once and as the rule stores it, so it can be
/// unticked: a style family first, and one that no song has any more last, with 0 songs.
List<SmartValueCount> smartValueCounts(
  SmartField field,
  SmartLibrary library, {
  List<String> picked = const [],
}) {
  if (field.kind == SmartValueKind.number) return const [];
  final choices = field.choices;
  if (choices != null) {
    final counts = _songCountsByValue(field, library);
    return [for (final value in choices) SmartValueCount(value, counts[value] ?? 0)];
  }
  final pickedByIdentity = <String, String>{};
  for (final value in picked) {
    pickedByIdentity.putIfAbsent(_identityOf(field, value), () => value);
  }
  return [
    for (final row in _listedValues(field, library, picked))
      SmartValueCount(
        pickedByIdentity.remove(_identityOf(field, row.value)) ?? row.value,
        row.songCount,
      ),
    for (final gone in pickedByIdentity.values) SmartValueCount(gone, 0),
  ];
}

/// Whether [a] and [b] are one value of [field] for a rule: a style under either of its groups, or
/// an artist, album or folder that matches the same songs. Compare the values of a rule with this.
bool isSameSmartValue(SmartField field, String a, String b) =>
    _identityOf(field, a) == _identityOf(field, b);

String _identityOf(SmartField field, String value) => switch (field) {
  SmartField.style => styleIdentity(value),
  SmartField.artist => smartArtistValue(value),
  SmartField.album => value.trim(),
  SmartField.folder => _folderPrefix(value),
  _ => value,
};

/// The values some song has, and the picked style families.
List<SmartValueCount> _listedValues(SmartField field, SmartLibrary library, List<String> picked) {
  if (field == SmartField.style) {
    return [
      for (final value in picked)
        if (styleFamilyName(value) != null)
          SmartValueCount(
            value,
            library.factsBySongId.values
                .where((f) => f.styles.any((s) => s.startsWith(value)))
                .length,
          ),
      ..._shownOrPicked(library.labels.styleCounts, library.labels.allStyleCounts, picked),
    ];
  }
  if (field == SmartField.language) {
    return _shownOrPicked(library.labels.languageCounts, library.labels.allLanguageCounts, picked);
  }
  final list = [
    for (final e in _songCountsByValue(field, library).entries) SmartValueCount(e.key, e.value),
  ];
  list.sort((a, b) {
    final byCount = b.songCount.compareTo(a.songCount);
    return byCount != 0 ? byCount : compareSortText(sortText(a.value), sortText(b.value));
  });
  return list;
}

Map<String, int> _songCountsByValue(SmartField field, SmartLibrary library) {
  final counts = <String, int>{};
  for (final song in library.songs) {
    for (final value in _valuesOf(field, song, library)) {
      counts[value] = (counts[value] ?? 0) + 1;
    }
  }
  return counts;
}

/// The labels of [all] that are in [shown] (not hidden by the user) or in [picked].
List<SmartValueCount> _shownOrPicked(
  List<LabelCount> shown,
  List<LabelCount> all,
  List<String> picked,
) {
  String identity(LabelCount count) => labelIdentity(count.kind, count.label);
  final offered = {
    for (final count in shown) identity(count),
    if (all.firstOrNull case final first?)
      for (final value in picked) labelIdentity(first.kind, value),
  };
  return [
    for (final count in all)
      if (offered.contains(identity(count))) SmartValueCount(count.label, count.songCount),
  ];
}

/// The Artist rule's value for [artist]: songs with no artist (blank or a "no artist" tag such as
/// "Unknown Artist") are one value, [smartUnknownArtist], shown as "Unknown artist" like the
/// Library's Artists tab (design review B05).
String smartArtistValue(String artist) =>
    isUnknownArtist(artist) ? smartUnknownArtist : artist.trim();

/// The stored value for "Unknown artist": not empty, so a saved rule keeps it, and itself a "no
/// artist" tag, so older rules saved with "Unknown Artist" still match the same songs.
const String smartUnknownArtist = '<unknown>';

Iterable<String> _valuesOf(SmartField field, LibrarySong song, SmartLibrary library) sync* {
  final facts = library.factsBySongId[song.id];
  if (field.ai && facts == null) return;
  switch (field) {
    case SmartField.mood:
      yield* facts!.moods.map((mood) => mood.name);
    case SmartField.energy:
      yield facts!.energyWord.name;
    case SmartField.instrument:
      yield* facts!.instruments.map((t) => t.name);
    case SmartField.key:
      if (facts!.musicalKey case final key?) yield key;
    case SmartField.vocals:
      yield facts!.hasVocals ? SmartYesNo.yes : SmartYesNo.no;
    case SmartField.artist:
      yield smartArtistValue(song.artist);
    case SmartField.album:
      if (song.album.trim() case final album when album.isNotEmpty) yield album;
    case SmartField.folder:
      yield song.relativePath;
    case SmartField.progression:
      yield* library.progressions.namesBySongId[song.id] ?? const {};
    case SmartField.liked:
      yield library.favouriteSongIds.contains(song.id) ? SmartYesNo.yes : SmartYesNo.no;
    case SmartField.rating:
      final stars = library.starsBySongId[song.id];
      for (final rating in SmartRating.values) {
        if (rating.matches(stars)) yield rating.name;
      }
    case SmartField.style ||
        SmartField.language ||
        SmartField.bpm ||
        SmartField.year ||
        SmartField.length ||
        SmartField.plays:
      return;
  }
}
