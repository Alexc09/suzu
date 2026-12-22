import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart' show ChordModel;
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../database/reload_on_table_updates.dart';
import '../providers.dart';
import '../queries/progression_queries.dart';
import 'chords_settings.dart';
import 'known_progressions.dart';
import 'library_progressions.dart';

/// Songs worked out at once: each brings about 10 KB of chords.
const int _songsPerStep = 250;

/// The stored progressions of all songs with chords, for the Library filter and smart playlists.
class LibraryProgressionsRepository {
  LibraryProgressionsRepository(this._db, this._known, this._tuning)
    : _rulesKey = progressionRulesKey(_known, _tuning);

  final AppDatabase _db;
  final List<KnownProgression> _known;
  final ChordProgressionTuning _tuning;
  final String _rulesKey;

  /// As they are stored now. [setting]: the chords a song without its own pick shows.
  Future<LibraryProgressions> load(ChordModel setting) async =>
      libraryProgressionsOf(await _db.savedProgressions(_rulesKey), setting: setting);

  /// Works out what is missing or was worked out with other rules, in a background isolate. Both
  /// models' chords, so a pick of the other one needs no work.
  Future<void> bringUpToDate() async {
    final songIds = {
      for (final saved in await _db.savedProgressions(_rulesKey))
        if (!saved.isReady) saved.songId,
    }.toList();
    for (var start = 0; start < songIds.length; start += _songsPerStep) {
      final chords = await _db.savedChordTexts(
        songIds.sublist(start, min(start + _songsPerStep, songIds.length)),
      );
      final names = await progressionNamesInBackground(chords, _known, _tuning);
      await _db.saveProgressions([
        for (final (index, song) in chords.indexed) (song, names[index]),
      ], _rulesKey);
    }
  }
}

/// [progressionNamesOf] each of [chords]. Its own function, so the isolate gets only these values.
Future<List<Set<String>?>> progressionNamesInBackground(
  List<SavedChordsText> chords,
  List<KnownProgression> known,
  ChordProgressionTuning tuning,
) => Isolate.run(
  () => [for (final song in chords) progressionNamesOf(song, known: known, tuning: tuning)],
);

final libraryProgressionsRepositoryProvider = Provider<LibraryProgressionsRepository>(
  (ref) => LibraryProgressionsRepository(
    ref.watch(databaseProvider),
    ref.watch(knownProgressionsProvider),
    ref.watch(tuningProvider).chordProgressions,
  ),
);

/// Keeps the stored progressions up to date from its first use on: after new, replaced and restored
/// chords, and once after an update of the app that changed the rules. Its state: it is at work.
class ProgressionsUpdater extends Notifier<bool> {
  bool _isRunning = false;
  bool _hasNewChords = false;

  @override
  bool build() {
    final db = ref.watch(databaseProvider);
    ref.watch(libraryProgressionsRepositoryProvider);
    // Songs too: a song whose file comes back shows its chords again.
    final updates = db
        .tableUpdates(TableUpdateQuery.onAllTables([db.songs, db.songChordResults]))
        .listen((_) => _update());
    ref.onDispose(updates.cancel);
    scheduleMicrotask(_update);
    return true;
  }

  Future<void> _update() async {
    _hasNewChords = true;
    if (_isRunning || !ref.mounted) return;
    _isRunning = true;
    state = true;
    try {
      while (_hasNewChords && ref.mounted) {
        _hasNewChords = false;
        await ref.read(libraryProgressionsRepositoryProvider).bringUpToDate();
      }
    } on Object catch (error, stack) {
      // The songs stay without names until the next change of songs or chords, or the next start.
      debugPrint('Chord progressions of the library: $error\n$stack');
    } finally {
      _isRunning = false;
      if (ref.mounted) state = false;
    }
  }
}

final progressionsUpdaterProvider = NotifierProvider<ProgressionsUpdater, bool>(
  ProgressionsUpdater.new,
);

/// The progressions of all songs with chords, live. The first use starts the updater but does not wait
/// for it: names it has still to work out come in later.
final libraryProgressionsProvider = FutureProvider<LibraryProgressions>((ref) {
  final db = ref.watch(databaseProvider);
  ref.listen(progressionsUpdaterProvider, (_, _) {});
  reloadOnTableUpdates(ref, db, [
    db.songs,
    db.songChordResults,
    db.songChordPicks,
    db.songProgressionResults,
  ]);
  final setting = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
  return ref.watch(libraryProgressionsRepositoryProvider).load(setting);
});
