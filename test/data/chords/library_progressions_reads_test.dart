import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chords_repository.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/progression_queries.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/shared/progressions/detected_progressions.dart';

import '../test_kit.dart';
import 'library_progressions_kit.dart';
import 'progression_test_kit.dart';

class _FastSetting extends ChordsSettingsController {
  @override
  ChordsSettings build() => const ChordsSettings();
}

/// Counts what is read of the stored progressions, and the rows that reach the main isolate for it.
class _CountedReads extends QueryInterceptor {
  int reads = 0;
  int rows = 0;

  void reset() => reads = rows = 0;

  @override
  Future<List<Map<String, Object?>>> runSelect(
    QueryExecutor executor,
    String statement,
    List<Object?> args,
  ) async {
    final result = await executor.runSelect(statement, args);
    if (statement.contains('song_progression_results')) {
      reads++;
      rows += result.length;
    }
    return result;
  }
}

const int _songCount = 600;
const int _songMs = 200000;
final String _rulesKey = progressionRulesKey(realKnownProgressions, const ChordProgressionTuning());

void main() {
  late AppDatabase db;
  late _CountedReads counted;
  late List<int> ids;

  setUp(() async {
    counted = _CountedReads();
    db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory().interceptWith(counted),
        closeStreamsSynchronously: true,
      ),
    );
  });
  tearDown(() => db.close());

  Future<void> saveNames(int songId, ChordModel model, String key, String? namesJson) => db
      .into(db.songProgressionResults)
      .insert(
        SongProgressionResultsCompanion.insert(
          songId: songId,
          model: model,
          rulesKey: key,
          namesJson: Value(namesJson),
        ),
      );

  Future<void> seedLibrary() async {
    ids = await seedSongs(db, [for (var i = 1; i <= _songCount; i++) scannedSong(i)]);
    final chords = chordsJsonOf(times(12, 'C G Am F'));
    await db.transaction(() async {
      for (final id in ids) {
        await db
            .into(db.songChordResults)
            .insert(
              SongChordResultsCompanion.insert(
                songId: id,
                model: ChordModel.fast,
                modelVersion: 1,
                songDurationMs: _songMs,
                chordsJson: chords,
                analysedAt: DateTime(2026),
              ),
            );
        await saveNames(id, ChordModel.fast, _rulesKey, '["axis"]');
      }
    });
  }

  ProviderContainer container() {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
        chordsSettingsProvider.overrideWith(_FastSetting.new),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> waitFor(bool Function() isRight) async {
    for (var i = 0; i < 400; i++) {
      if (isRight()) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('It never came');
  }

  /// Long enough for whatever a change starts: these tests expect nothing.
  Future<void> letItSettle() => Future<void>.delayed(const Duration(milliseconds: 200));

  test('a saved chord result brings no row per song to the main isolate', () async {
    await seedLibrary();
    final reader = container();
    final counts = <int?>[];
    reader
      ..listen(detectedProgressionCountProvider, (_, next) => counts.add(next))
      ..listen(libraryProgressionsProvider, (_, _) {});
    await waitFor(
      () => reader.read(libraryProgressionsProvider).value != null && counts.isNotEmpty,
    );
    await letItSettle();
    expect(counts, [1]);
    expect(counted.rows, lessThan(20), reason: 'the first read');

    counted.reset();
    await seedChords(db, ids[5], times(12, 'C Am Dm G'));
    await waitFor(() => counts.length == 2);
    await letItSettle();
    expect(counts, [1, 2]);
    final library = reader.read(libraryProgressionsProvider).value!;
    expect(library.namesBySongId, hasLength(_songCount));
    expect(library.namesBySongId[ids[5]], {'turnaround'});
    expect(library.waitingSongIds, isEmpty);
    expect(counted.reads, greaterThan(0));
    expect(counted.rows, lessThan(20));
  });

  test('Home alone never reads the songs of the progressions', () async {
    await seedLibrary();
    final reader = container();
    reader.listen(detectedProgressionCountProvider, (_, _) {});
    await waitFor(() => reader.read(detectedProgressionCountProvider) == 1);
    expect(reader.read(libraryProgressionsProvider.exists), isFalse);
  });

  test('songs with the same progressions share them, also with the read before', () async {
    await seedLibrary();
    final reads = <LibraryProgressions>[];
    final watching = LibraryProgressionsRepository(
      db,
      realKnownProgressions,
      const ChordProgressionTuning(),
    ).watch(ChordModel.fast, const []).listen(reads.add);
    addTearDown(watching.cancel);
    await waitFor(() => reads.length == 1);
    // A change of nothing that shows.
    await db.customUpdate('UPDATE songs SET title = title', updates: {db.songs});
    await letItSettle();
    expect(reads, hasLength(1));
    await db.customUpdate(
      'UPDATE songs SET is_missing = 1 WHERE id = ${ids[0]}',
      updates: {db.songs},
    );
    await waitFor(() => reads.length == 2);
    final sets = {
      ...Set<Set<String>>.identity()
        ..addAll([for (final read in reads) ...read.namesBySongId.values]),
    };
    expect(sets, hasLength(1));
    expect(reads.last.namesBySongId, hasLength(_songCount - 1));
  });

  test('nothing is read while all that shows it is hidden, and all is right after', () async {
    await seedLibrary();
    final reader = container();
    final tile = reader.listen(detectedProgressionCountProvider, (_, _) {});
    final page = reader.listen(libraryProgressionsProvider, (_, _) {});
    await waitFor(
      () => reader.read(progressionsUpdaterProvider) == ProgressionsWork.done && tile.read() == 1,
    );
    await letItSettle();
    tile.pause();
    page.pause();
    counted.reset();
    await seedChords(db, ids[5], times(12, 'C Am Dm G'));
    await letItSettle();
    expect(counted.reads, 0);

    // One of the two shows again.
    tile.resume();
    await waitFor(() => tile.read() == 2);
    page.resume();
    await waitFor(() => page.read().value?.namesBySongId[ids[5]]?.single == 'turnaround');
    await letItSettle();

    tile.pause();
    page.pause();
    counted.reset();
    tile.resume();
    page.resume();
    await letItSettle();
    expect(counted.reads, 0, reason: 'nothing changed meanwhile');
  });

  test('SQLite and the app agree on which chords still count', () async {
    ids = await seedSongs(db, [scannedSong(1, durationMs: _songMs)]);
    for (final model in ChordModel.values) {
      for (final version in [0, 1, 2]) {
        for (final difference in [-1001, -1000, 0, 1000, 1001]) {
          await db.delete(db.songChordResults).go();
          await seedChords(
            db,
            ids.single,
            '',
            model: model,
            modelVersion: version,
            songDurationMs: _songMs + difference,
          );
          expect(
            await db.songsByProgressions(ChordModel.fast, _rulesKey),
            isChordResultUsable(
                  model,
                  modelVersion: version,
                  analysedDurationMs: _songMs + difference,
                  songDurationMs: _songMs,
                )
                ? hasLength(1)
                : isEmpty,
            reason: '$model, version $version, $difference ms',
          );
        }
      }
    }
  });

  test(
    'every mix of models, picks, old rules and hidden songs gives what the songs show',
    () async {
      final random = Random(7);
      ids = await seedSongs(db, [for (var i = 1; i <= 300; i++) scannedSong(i)]);
      const nameTexts = [null, '[]', '["axis"]', '["turnaround","axis"]', '["own-1","axis"]'];
      final expectedNames = {for (final model in ChordModel.values) model: <int, Set<String>>{}};
      final expectedWaiting = {for (final model in ChordModel.values) model: <int>{}};
      final expectedToWorkOut = <int>{};
      await db.transaction(() async {
        for (final id in ids) {
          final isMissing = random.nextInt(8) == 0;
          if (isMissing) await db.customStatement('UPDATE songs SET is_missing = 1 WHERE id = $id');
          final usable = <ChordModel, ({bool isReady, String? names})>{};
          for (final model in ChordModel.values) {
            if (random.nextInt(3) == 0) continue;
            final version = random.nextInt(5) == 0 ? 0 : 1;
            await seedChords(db, id, '', model: model, modelVersion: version);
            final state = random.nextInt(4);
            final names = state == 0 ? null : nameTexts[random.nextInt(nameTexts.length)];
            if (state > 0) await saveNames(id, model, state == 1 ? 'old rules' : _rulesKey, names);
            if (version == 1 && !isMissing) usable[model] = (isReady: state > 1, names: names);
          }
          final pick = [null, ...ChordModel.values][random.nextInt(3)];
          if (pick != null) await db.chordQueries.savePick(id, pick);
          if (usable.values.any((chords) => !chords.isReady)) expectedToWorkOut.add(id);
          if (usable.isEmpty) continue;
          for (final setting in ChordModel.values) {
            final shown = usable[pick ?? setting] ?? usable.values.single;
            if (!shown.isReady) expectedWaiting[setting]!.add(id);
            if (shown.names case final names?) {
              expectedNames[setting]![id] = {
                for (final name in ['axis', 'turnaround', if (shown.isReady) 'own-1'])
                  if (names.contains('"$name"')) name,
              };
            }
          }
        }
      });
      for (final setting in ChordModel.values) {
        final library = libraryProgressionsOf(await db.songsByProgressions(setting, _rulesKey));
        expect(library.namesBySongId, expectedNames[setting]);
        expect(library.waitingSongIds, expectedWaiting[setting]);
        final detected = await db.watchDetectedProgressions(setting, _rulesKey).first;
        expect(detected.ids, containsAll(library.songCountsByName.keys));
        expect(detected.ids.difference(library.songCountsByName.keys.toSet()), isEmpty);
        expect(detected.hasWaitingSongs, isTrue);
      }
      final toWorkOut = <int>[];
      while (true) {
        final step = await db.songIdsToWorkOut(
          _rulesKey,
          afterSongId: toWorkOut.lastOrNull ?? 0,
          limit: 7,
        );
        if (step.isEmpty) break;
        toWorkOut.addAll(step);
      }
      expect(toWorkOut, expectedToWorkOut.toList());
    },
  );

  test('without chords there is nothing', () async {
    ids = await seedSongs(db, [scannedSong(1)]);
    expect(await db.songsByProgressions(ChordModel.fast, _rulesKey), isEmpty);
    expect(await db.songIdsByShownModel(ChordModel.fast), isEmpty);
    final detected = await db.watchDetectedProgressions(ChordModel.fast, _rulesKey).first;
    expect(detected.ids, isEmpty);
    expect(detected.hasWaitingSongs, isFalse);
  });
}
