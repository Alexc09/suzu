import 'dart:async';
import 'dart:isolate';
import 'dart:math';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart' show ChordModel;
import '../config/tuning.dart';
import '../database/app_database.dart';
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

  /// [load], again after each change; the same progressions are not sent again.
  Stream<LibraryProgressions> watch(ChordModel setting) => _db
      .watchSavedProgressions(_rulesKey)
      .map((saved) => libraryProgressionsOf(saved, setting: setting))
      .distinct();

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

/// [progressionNamesOf] each of [chords]. A song that can't be worked through gets null, as one without
/// chords: no rule matches it, nothing waits for it, and it never stops the others. Its own function, so the isolate gets only these values.
Future<List<Set<String>?>> progressionNamesInBackground(
  List<SavedChordsText> chords,
  List<KnownProgression> known,
  ChordProgressionTuning tuning,
) => Isolate.run(() => [for (final song in chords) _namesOrNull(song, known, tuning)]);

Set<String>? _namesOrNull(
  SavedChordsText song,
  List<KnownProgression> known,
  ChordProgressionTuning tuning,
) {
  try {
    return progressionNamesOf(song, known: known, tuning: tuning);
  } on Object catch (error, stack) {
    debugPrint('Chord progressions of song ${song.songId}: $error\n$stack');
    return null;
  }
}

final libraryProgressionsRepositoryProvider = Provider<LibraryProgressionsRepository>(
  (ref) => LibraryProgressionsRepository(
    ref.watch(databaseProvider),
    ref.watch(knownProgressionsProvider),
    ref.watch(tuningProvider).chordProgressions,
  ),
);

enum ProgressionsWork {
  working,

  /// Every song has its names, or they are just being read again.
  done,

  /// Something other than one song's chords went wrong. The next change of songs or chords, or the
  /// next start of the app, tries again.
  failed,
}

/// Keeps the stored progressions up to date from its first use on: after new, replaced and restored
/// chords, and once after an update of the app that changed the rules.
class ProgressionsUpdater extends Notifier<ProgressionsWork> {
  Future<void>? _running;
  bool _hasNewChords = false;

  @override
  ProgressionsWork build() {
    final db = ref.watch(databaseProvider);
    ref.watch(libraryProgressionsRepositoryProvider);
    // Songs too: a song whose file comes back shows its chords again.
    final updates = db
        .tableUpdates(TableUpdateQuery.onAllTables([db.songs, db.songChordResults]))
        .listen((_) => bringUpToDate());
    ref.onDispose(updates.cancel);
    scheduleMicrotask(bringUpToDate);
    return ProgressionsWork.working;
  }

  /// Completes, without an error, when nothing is left to do or it failed.
  Future<void> bringUpToDate() {
    _hasNewChords = true;
    return _running ??= _work().whenComplete(() => _running = null);
  }

  Future<void> _work() async {
    if (!ref.mounted) return;
    state = ProgressionsWork.working;
    try {
      while (_hasNewChords && ref.mounted) {
        _hasNewChords = false;
        await ref.read(libraryProgressionsRepositoryProvider).bringUpToDate();
      }
      if (ref.mounted) state = ProgressionsWork.done;
    } on Object catch (error, stack) {
      debugPrint('Chord progressions of the library: $error\n$stack');
      if (ref.mounted) state = ProgressionsWork.failed;
    }
  }
}

final progressionsUpdaterProvider = NotifierProvider<ProgressionsUpdater, ProgressionsWork>(
  ProgressionsUpdater.new,
);

/// Nothing is at work on the songs that still wait for their names. Nobody waits for them then.
final hasProgressionsFailedProvider = Provider<bool>(
  (ref) => ref.watch(progressionsUpdaterProvider) == ProgressionsWork.failed,
);

/// The progressions of all songs with chords, live; equal ones are not sent again. The first use
/// starts the updater but does not wait for it: names it has still to work out come in later.
final libraryProgressionsProvider = StreamProvider<LibraryProgressions>((ref) {
  ref.listen(progressionsUpdaterProvider, (_, _) {});
  final setting = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
  return ref.watch(libraryProgressionsRepositoryProvider).watch(setting);
});
