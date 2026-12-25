import 'dart:async';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/library_chords_service.dart';
import '../../platform/models.dart' show ChordModel;
import '../../platform/providers.dart';
import '../chords/chords_repository.dart';
import '../config/tuning.dart';
import '../providers.dart';
import '../queries/library_chords_queries.dart';
import 'library_chords_plan.dart';

/// What the run needs to know from the app's start. lib/app fills it in.
class LibraryChordsStart {
  const LibraryChordsStart({this.scanEnded = _atOnce, this.cutOffSongIds = _none});

  static Future<void> _atOnce() async {}
  static Future<Set<int>> _none() async => const {};

  /// Done when the scan at the app's start has ended: only that scan tells which results are of a
  /// song that has another MediaStore id now, so none is saved before.
  final Future<void> Function() scanEnded;

  /// MediaStore ids of the songs whose save was cut off: their file is not the song's now.
  final Future<Set<int>> Function() cutOffSongIds;
}

final libraryChordsStartProvider = Provider<LibraryChordsStart>(
  (ref) => const LibraryChordsStart(),
);

/// "Analyse chords for all songs": starts and stops the run, keeps it in step with the library and
/// saves its results. The state is the run's status. Read at the app's start, so results that came
/// while the app was closed are saved.
class LibraryChordsController extends Notifier<LibraryChordsStatus> {
  LibraryChordsService get _service => ref.read(libraryChordsServiceProvider);
  LibraryChordsTuning get _tuning => ref.read(tuningProvider).libraryChords;

  /// The end of the last [_serial] work.
  Future<void> _queue = Future.value();
  bool _mayTakeResults = false;
  bool _isSavePlanned = false;

  @override
  LibraryChordsStatus build() {
    final service = ref.watch(libraryChordsServiceProvider);
    final db = ref.watch(databaseProvider);
    final statuses = service.statuses.listen(_onStatus);
    // Not on new chords: the run knows its own, and other ones only make it do a song again.
    final songChanges = db
        .tableUpdates(TableUpdateQuery.onTable(db.songs))
        .listen((_) => unawaited(followLibrary()));
    ref.onDispose(statuses.cancel);
    ref.onDispose(songChanges.cancel);
    unawaited(_start());
    return LibraryChordsStatus.none;
  }

  Future<void> _start() async {
    try {
      final status = await _service.status();
      if (ref.mounted) state = status;
      await ref.read(libraryChordsStartProvider).scanEnded();
      if (!ref.mounted) return;
      _mayTakeResults = true;
      await _saveResults();
      // Also has the work scheduled again, should Android have dropped it.
      await followLibrary();
    } on Object catch (error, stack) {
      debugPrint('Chords of all songs: could not start: $error\n$stack');
    }
  }

  /// Works out [model]'s chords for every song that has none.
  Future<void> start(ChordModel model, {required bool onlyWhileCharging}) => _serial(() async {
    final songs = await _songsWithout(model);
    await _service.start(songs, model: model, onlyWhileCharging: onlyWhileCharging);
  });

  Future<void> stop() => _serial(() => _service.stop());

  Future<void> setOnlyWhileCharging(bool onlyWhileCharging) =>
      _logged(() => _serial(() => _service.setOnlyWhileCharging(onlyWhileCharging)));

  /// False while the AI features are off: the run waits.
  Future<void> setAllowed(bool isAllowed) =>
      _logged(() => _serial(() => _service.setAllowed(isAllowed)));

  /// Songs at work start again, also those the user opened. Once this is done, no chords of the old
  /// files are saved any more ([isSoundSame] false).
  Future<void> songFilesChanged(List<int> mediaStoreIds, {required bool isSoundSame}) =>
      _serial(() => _service.songFilesChanged(mediaStoreIds, isSoundSame: isSoundSame));

  Future<List<LibraryChordsSong>> _songsWithout(ChordModel model) async {
    final cutOffIds = await ref.read(libraryChordsStartProvider).cutOffSongIds();
    final plan = libraryChordsPlanOf(
      await ref.read(databaseProvider).songsWithChordModels(),
      model,
      tuning: _tuning,
    );
    return [
      for (final song in plan.songs)
        if (!cutOffIds.contains(song.mediaStoreId)) song,
    ];
  }

  /// The library changed, or a restore brought chords or took them back: the run goes on with the
  /// songs that have none. In [_serial] with the saves: a song whose chords are just being saved
  /// would otherwise look as if it had none.
  Future<void> followLibrary() => _logged(
    () => _serial(() async {
      final status = await _service.status();
      if (status.hasSongsLeft) await _service.follow(await _songsWithout(status.model));
    }),
  );

  void _onStatus(LibraryChordsStatus status) {
    if (!ref.mounted) return;
    state = status;
    final batchSize = switch (status.model) {
      ChordModel.fast => _tuning.saveBatchFastSongCount,
      // Minutes of work each.
      ChordModel.detailed => 1,
    };
    final isAtWork = status.activity == LibraryChordsActivity.running;
    final isBatchReady = status.waitingResultCount >= (isAtWork ? batchSize : 1);
    if (isBatchReady && !_isSavePlanned) unawaited(_saveResults());
  }

  Future<void> _saveResults() {
    if (!_mayTakeResults) return Future.value();
    _isSavePlanned = true;
    return _logged(
      () => _serial(() async {
        _isSavePlanned = false;
        while (ref.mounted) {
          final results = await _service.takeResults(_tuning.saveBatchFastSongCount);
          if (results.isEmpty) return;
          await _save(results);
          await _service.confirmResults([for (final result in results) result.mediaStoreId]);
        }
      }),
    );
  }

  Future<void> _save(List<LibraryChordsResult> results) async {
    final cutOffIds = await ref.read(libraryChordsStartProvider).cutOffSongIds();
    final songIds = await ref.read(databaseProvider).songIdsByMediaStoreId([
      for (final result in results) result.mediaStoreId,
    ]);
    // A song that was deleted meanwhile has no id.
    await ref.read(chordsRepositoryProvider).saveAll([
      for (final result in results)
        if (songIds[result.mediaStoreId] case final songId?
            when !cutOffIds.contains(result.mediaStoreId))
          (songId: songId, chords: result.chords, songDurationMs: result.durationMs),
    ]);
  }

  /// Runs [work] after every earlier one. The caller gets its error; the next ones still run.
  Future<void> _serial(Future<void> Function() work) {
    final run = _queue.then((_) => ref.mounted ? work() : Future<void>.value());
    _queue = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  /// For work nobody waits for: results that could not be saved stay with the run, and the next
  /// status or app start tries again.
  Future<void> _logged(Future<void> Function() work) async {
    try {
      await work();
    } on Object catch (error, stack) {
      // Cut short because the app closes: goes on at its next start.
      if (ref.mounted) debugPrint('Chords of all songs: $error\n$stack');
    }
  }
}

final libraryChordsProvider = NotifierProvider<LibraryChordsController, LibraryChordsStatus>(
  LibraryChordsController.new,
);

/// Every song on the phone with the models whose chords it has, live while a screen shows it.
final songsWithChordModelsProvider = StreamProvider.autoDispose<List<SongWithChordModels>>(
  (ref) => ref.watch(databaseProvider).watchSongsWithChordModels(),
);
