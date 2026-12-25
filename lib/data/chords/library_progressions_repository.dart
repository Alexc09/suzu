import 'dart:async';
import 'dart:isolate';

import 'package:collection/collection.dart';
import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/models.dart' show ChordModel;
import '../config/tuning.dart';
import '../database/app_database.dart';
import '../providers.dart';
import '../queries/own_progression_queries.dart';
import '../queries/progression_queries.dart';
import 'chords_settings.dart';
import 'known_progressions.dart';
import 'library_progressions.dart';
import 'own_progression.dart';
import 'own_progressions_repository.dart';

/// Songs worked out at once: each brings about 10 KB of chords.
const int _songsPerStep = 250;

/// The stored progressions of all songs with chords, for the Library filter and smart playlists.
class LibraryProgressionsRepository {
  LibraryProgressionsRepository(this._db, this._known, this._tuning);

  final AppDatabase _db;

  /// Those of the file; the user's own are read from the database.
  final List<KnownProgression> _known;
  final ChordProgressionTuning _tuning;

  /// In an order of their own, so that a restored backup changes no rules.
  List<KnownProgression> _withOwn(List<OwnProgression> own) => [
    ..._known,
    for (final progression in own.sortedBy((progression) => progression.id)) progression.asKnown,
  ];

  String _rulesKeyOf(List<OwnProgression> own) => progressionRulesKey(_withOwn(own), _tuning);

  /// As they are stored now. [setting]: the chords a song without its own pick shows.
  Future<LibraryProgressions> load(ChordModel setting) async {
    final own = await _db.readOwnProgressions();
    return libraryProgressionsOf(
      await _db.songsByProgressions(setting, _rulesKeyOf(own)),
      ownIds: {for (final progression in own) progression.id},
    );
  }

  /// [load], again after each change of songs and chords; the same progressions are not sent again. [own]:
  /// the user's own as they are now.
  Stream<LibraryProgressions> watch(ChordModel setting, List<OwnProgression> own) {
    final ownIds = {for (final progression in own) progression.id};
    return _db
        .watchSongsByProgressions(setting, _rulesKeyOf(own))
        .map((groups) => libraryProgressionsOf(groups, ownIds: ownIds));
  }

  /// Only which progressions the songs have, for what shows no songs; otherwise as [watch].
  Stream<DetectedProgressions> watchDetected(ChordModel setting, List<OwnProgression> own) =>
      _db.watchDetectedProgressions(setting, _rulesKeyOf(own));

  /// How many songs would repeat a loop that the user is typing, as they would count once it is saved.
  /// Null when [isCancelled] says that nobody waits for it any more. [replacesId]: the own progression
  /// being edited.
  Future<int?> countSongsWith(
    List<OwnStep> steps,
    ChordModel setting, {
    String? replacesId,
    bool Function()? isCancelled,
  }) async {
    final draft = OwnProgression(
      id: ownProgressionIdOf(0),
      name: '',
      steps: steps,
      createdAt: DateTime(0),
    );
    final others = (await _db.readOwnProgressions()).where((own) => own.id != replacesId);
    final known = _withOwn([...others, draft]);
    var count = 0;
    for (final MapEntry(key: model, value: songIds) in (await _db.songIdsByShownModel(
      setting,
    )).entries) {
      for (final step in songIds.slices(_songsPerStep)) {
        if (isCancelled?.call() ?? false) return null;
        final chords = await _db.savedChordTexts(step);
        final names = await progressionNamesInBackground(
          [
            for (final song in chords)
              if (song.model == model) song,
          ],
          known,
          _tuning,
        );
        count += names.where((ids) => ids?.contains(draft.id) ?? false).length;
      }
    }
    return isCancelled?.call() ?? false ? null : count;
  }

  /// Works out what is missing or was worked out with other rules, in a background isolate. Both
  /// models' chords, so a pick of the other one needs no work. Stops when the user changes their own
  /// progressions meanwhile: the names would be old ones.
  Future<void> bringUpToDate() async {
    final own = await _db.readOwnProgressions();
    final known = _withOwn(own);
    final rulesKey = _rulesKeyOf(own);
    var lastSongId = 0;
    while (true) {
      final songIds = await _db.songIdsToWorkOut(
        rulesKey,
        afterSongId: lastSongId,
        limit: _songsPerStep,
      );
      if (songIds.isEmpty || _rulesKeyOf(await _db.readOwnProgressions()) != rulesKey) return;
      lastSongId = songIds.last;
      final chords = await _db.savedChordTexts(songIds);
      final names = await progressionNamesInBackground(chords, known, _tuning);
      await _db.saveProgressions([
        for (final (index, song) in chords.indexed) (song, names[index]),
      ], rulesKey);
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
/// chords, after a change of the user's own progressions, and once after an update of the app that
/// changed the rules. While all that listens is hidden, new changes wait until it shows again.
class ProgressionsUpdater extends Notifier<ProgressionsWork> {
  Future<void>? _running;
  bool _hasNewChords = false;

  @override
  ProgressionsWork build() {
    final db = ref.watch(databaseProvider);
    ref.watch(libraryProgressionsRepositoryProvider);
    var isHidden = false;
    // Songs too: a song whose file comes back shows its chords again.
    final updates = db
        .tableUpdates(
          TableUpdateQuery.onAllTables([db.songs, db.songChordResults, db.ownProgressions]),
        )
        .listen((_) {
          _hasNewChords = true;
          if (!isHidden) bringUpToDate();
        });
    ref
      ..onDispose(updates.cancel)
      ..onCancel(() => isHidden = true)
      ..onResume(() {
        isHidden = false;
        // Not at once: it changes the state, and widgets may be building.
        if (_hasNewChords) scheduleMicrotask(bringUpToDate);
      });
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

/// The progressions of all songs with chords, live; equal ones are not sent again. For what shows or
/// picks songs by them: it takes a moment in a large library, [detectedProgressionsProvider] does not.
final libraryProgressionsProvider = StreamProvider<LibraryProgressions>(
  (ref) => _live(ref, (repository, setting, own) => repository.watch(setting, own)),
);

/// Which progressions the songs have, live, for a number of them.
final detectedProgressionsProvider = StreamProvider<DetectedProgressions>(
  (ref) => _live(ref, (repository, setting, own) => repository.watchDetected(setting, own)),
);

/// The first use starts the updater but does not wait for it: names it has still to work out come in
/// later.
Stream<T> _live<T>(
  Ref ref,
  Stream<T> Function(
    LibraryProgressionsRepository repository,
    ChordModel setting,
    List<OwnProgression> own,
  )
  watch,
) async* {
  ref.listen(progressionsUpdaterProvider, (_, _) {});
  final setting = ref.watch(chordsSettingsProvider.select((settings) => settings.model));
  final repository = ref.watch(libraryProgressionsRepositoryProvider);
  yield* watch(repository, setting, await ref.watch(ownProgressionsProvider.future));
}
