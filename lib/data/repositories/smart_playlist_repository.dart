import 'dart:isolate';

import 'package:drift/drift.dart' show InsertMode, Value;

import '../clock.dart';
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../logic/smart_rule_matching.dart';
import '../logic/smart_rules.dart';
import '../logic/song_sort.dart';
import '../queries/playlist_names.dart';
import 'song_facts_repository.dart';

export '../logic/smart_rule_matching.dart';
export '../logic/smart_rules.dart';
export '../queries/playlist_names.dart' show playlistNameKey;

/// Why a typed playlist name can't be saved.
enum AnyPlaylistNameProblem { empty, taken }

/// The result of [SmartPlaylistRepository.checkName]: no [problem] means the name can be saved.
typedef AnyPlaylistNameCheck = ({AnyPlaylistNameProblem? problem, String? clashingName});

/// Smart playlists: saving them, and loading what their rules look at.
class SmartPlaylistRepository {
  SmartPlaylistRepository(this._db, this._clock, this._facts, this._playRule);

  final AppDatabase _db;
  final Clock _clock;
  final SongFactsRepository _facts;
  final PlayTuning _playRule;

  /// Every smart playlist in creation order, live.
  Stream<List<SmartPlaylist>> watchAll() =>
      _db.smartPlaylistQueries.watchAll().map((rows) => [for (final r in rows) _fromRow(r)]);

  Future<List<SmartPlaylist>> all() async => [
    for (final r in await _db.smartPlaylistQueries.all()) _fromRow(r),
  ];

  Future<SmartPlaylist?> byId(int id) async {
    final row = await _db.smartPlaylistQueries.byId(id);
    return row == null ? null : _fromRow(row);
  }

  /// Saves a new smart playlist and returns its id. [name] is trimmed and must not be empty;
  /// unfinished rules are left out. Callers check the name with [checkName] first.
  Future<int> create(String name, List<SmartRule> rules) {
    final now = _clock();
    return _db.smartPlaylistQueries.insertRow(
      SmartPlaylistsCompanion.insert(
        name: _checkedName(name),
        rulesJson: _rulesText(rules),
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> rename(int id, String name) =>
      _update(id, SmartPlaylistsCompanion(name: Value(_checkedName(name))));

  Future<void> updateRules(int id, List<SmartRule> rules) =>
      _update(id, SmartPlaylistsCompanion(rulesJson: Value(_rulesText(rules))));

  /// The rule builder's "Save changes": name and rules at once.
  Future<void> update(int id, {required String name, required List<SmartRule> rules}) => _update(
    id,
    SmartPlaylistsCompanion(name: Value(_checkedName(name)), rulesJson: Value(_rulesText(rules))),
  );

  /// Remembers how the playlist's page is sorted. Leaves `updatedAt` alone: the playlist itself
  /// does not change.
  Future<void> saveSort(int id, SongSortChoice sort) => _db.smartPlaylistQueries.updateRow(
    id,
    SmartPlaylistsCompanion(
      sortKey: Value(sort.key.name),
      isSortDescending: Value(sort.isDescending),
    ),
  );

  Future<void> _update(int id, SmartPlaylistsCompanion changes) async {
    final updated = await _db.smartPlaylistQueries.updateRow(
      id,
      changes.copyWith(updatedAt: Value(_clock())),
    );
    if (updated == 0) throw StateError('No smart playlist with id $id.');
  }

  /// Deletes it and returns it as it was (for Undo), or null when there was none.
  Future<SmartPlaylist?> delete(int id) => _db.transaction(() async {
    final playlist = await byId(id);
    if (playlist != null) await _db.smartPlaylistQueries.deleteRow(id);
    return playlist;
  });

  /// Puts [playlist] back exactly as it was: same id, name, rules, times and sort, so it returns to
  /// its place. Undo of [delete]. When another playlist has taken its name since, it gets a number
  /// behind it.
  Future<void> restore(SmartPlaylist playlist) => _db.transaction(() async {
    final otherNames = await _db.playlistNames(exceptSmartPlaylistId: playlist.id);
    await _db
        .into(_db.smartPlaylists)
        .insert(
          SmartPlaylistsCompanion.insert(
            id: Value(playlist.id),
            name: freePlaylistName(otherNames, playlist.name),
            rulesJson: smartRulesToJsonText(playlist.rules),
            createdAt: playlist.createdAt,
            updatedAt: playlist.updatedAt,
            sortKey: Value(playlist.sort?.key.name),
            isSortDescending: Value(playlist.sort?.isDescending),
          ),
          mode: InsertMode.insertOrReplace,
        );
  });

  /// Undo of "Save changes" in the rule builder: name and rules are as in [before] again. False when
  /// another playlist, normal or smart, has the old name now: nothing changes then. One that was
  /// deleted since stays deleted.
  Future<bool> undoEdit(SmartPlaylist before) => _db.transaction(() async {
    if (await byId(before.id) == null) return true;
    final otherNames = await takenNames(exceptSmartPlaylistId: before.id);
    if (isPlaylistNameIn(otherNames, before.name)) return false;
    // Only what the edit changed: a sort order picked since then stays.
    await _db.smartPlaylistQueries.updateRow(
      before.id,
      SmartPlaylistsCompanion(
        name: Value(before.name),
        rulesJson: Value(smartRulesToJsonText(before.rules)),
        updatedAt: Value(before.updatedAt),
      ),
    );
    return true;
  });

  /// Every playlist name in use, normal and smart playlists alike (user decision 2026-12-06:
  /// names are unique across both kinds). Leave out the playlist being renamed with
  /// [exceptSmartPlaylistId] or [exceptPlaylistId].
  Future<List<String>> takenNames({int? exceptSmartPlaylistId, int? exceptPlaylistId}) =>
      _db.playlistNames(
        exceptSmartPlaylistId: exceptSmartPlaylistId,
        exceptPlaylistId: exceptPlaylistId,
      );

  /// Checks [typed] against every other playlist of either kind, plus [alsoTaken] (pass the
  /// built-in Favourites list's on-screen name). Keeping a playlist's own name, or changing only
  /// its case, is allowed. [AnyPlaylistNameCheck.clashingName] is the other playlist's name as it is
  /// written, for "You already have a playlist called “X”."
  Future<AnyPlaylistNameCheck> checkName(
    String typed, {
    int? exceptSmartPlaylistId,
    int? exceptPlaylistId,
    Iterable<String> alsoTaken = const [],
  }) async {
    if (typed.trim().isEmpty) return (problem: AnyPlaylistNameProblem.empty, clashingName: null);
    final wanted = playlistNameKey(typed);
    final taken = [
      ...await takenNames(
        exceptSmartPlaylistId: exceptSmartPlaylistId,
        exceptPlaylistId: exceptPlaylistId,
      ),
      ...alsoTaken,
    ];
    for (final name in taken) {
      if (playlistNameKey(name) == wanted) {
        return (problem: AnyPlaylistNameProblem.taken, clashingName: name);
      }
    }
    return (problem: null, clashingName: null);
  }

  /// [baseName] ("New smart playlist"), or [numberedName] 2, 3 … when that is taken by any
  /// playlist of either kind (or by [alsoTaken]).
  Future<String> suggestName(
    String baseName,
    String Function(int number) numberedName, {
    Iterable<String> alsoTaken = const [],
  }) async {
    final taken = {
      for (final name in [...await takenNames(), ...alsoTaken]) playlistNameKey(name),
    };
    if (!taken.contains(playlistNameKey(baseName))) return baseName;
    for (var n = 2; ; n++) {
      final candidate = numberedName(n);
      if (!taken.contains(playlistNameKey(candidate))) return candidate;
    }
  }

  /// Everything the rules look at: present songs, their AI tags after fixes (key included),
  /// favourites, ratings and all-time play counts. Without the chord progressions
  /// ([SmartLibrary.withProgressions]).
  Future<SmartLibrary> loadLibrary() async {
    final songs = await _db.songQueries.watchLibrarySongs().first;
    final facts = await _facts.libraryFacts();
    final favourites = await _db.favouriteQueries.allFavouriteSongIds();
    final stars = await _db.favouriteQueries.allRatings();
    final plays = await _db.playEventQueries.allTimePlayCounts(_playRule);
    return Isolate.run(
      () => SmartLibrary(
        songs: songs,
        labels: facts.labels,
        factsBySongId: facts.factsBySongId,
        favouriteSongIds: favourites,
        starsBySongId: stars,
        playCountsBySongId: plays,
      ),
    );
  }

  static SmartPlaylist _fromRow(SmartPlaylistRow row) => SmartPlaylist(
    id: row.id,
    name: row.name,
    rules: smartRulesFromJsonText(row.rulesJson),
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    sort: SongSortChoice.fromSaved(row.sortKey, isDescending: row.isSortDescending),
  );

  static String _rulesText(List<SmartRule> rules) =>
      smartRulesToJsonText(rules.where((r) => r.isReady));

  static String _checkedName(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw ArgumentError.value(name, 'name', 'must not be empty');
    return trimmed;
  }
}

/// Each smart playlist's song ids by title, worked out in a background isolate.
Future<Map<int, List<int>>> songIdsOfSmartPlaylistsInBackground(
  List<SmartPlaylist> playlists,
  SmartLibrary library,
) => Isolate.run(() => songIdsOfSmartPlaylists(playlists, library));
