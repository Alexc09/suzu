import 'dart:isolate';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/logic/smart_rule_matching.dart';
import 'package:music_player/data/logic/smart_rules.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/progression_queries.dart';
import 'package:music_player/platform/models.dart';

import '../test_kit.dart';
import 'library_progressions_kit.dart';
import 'progression_test_kit.dart';

class _FastSetting extends ChordsSettingsController {
  @override
  ChordsSettings build() => const ChordsSettings();
}

/// Breaks the first song that is compared with it.
class _ThrowsOnce extends KnownProgression {
  _ThrowsOnce()
    : super(
        name: 'broken',
        group: ProgressionGroup.pop,
        steps: const [
          (semitones: 1, isMinor: true),
          (semitones: 3, isMinor: true),
          (semitones: 6, isMinor: true),
        ],
      );

  /// The key of the rules is worked out here, the songs in another isolate.
  final SendPort _here = Isolate.current.controlPort;
  bool _hasBroken = false;

  @override
  bool get isChain {
    if (_hasBroken || Isolate.current.controlPort == _here) return false;
    _hasBroken = true;
    throw StateError('broken');
  }
}

const _tuning = ChordProgressionTuning();
final _axis = times(12, 'C G Am F');
final _turnaround = times(12, 'C Am Dm G');

void main() {
  late AppDatabase db;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [for (var i = 1; i <= 4; i++) scannedSong(i)]);
  });
  tearDown(() => db.close());

  LibraryProgressionsRepository repository({
    List<KnownProgression>? known,
    ChordProgressionTuning tuning = _tuning,
  }) => LibraryProgressionsRepository(db, known ?? realKnownProgressions, tuning);

  Future<Map<int, Set<String>>> namesAfterUpdate() async {
    await repository().bringUpToDate();
    final loaded = await repository().load();
    expect(loaded.waitingSongIds, isEmpty);
    return loaded.namesBySongId;
  }

  test('songs with chords get their names; a song without detected chords has none', () async {
    await seedChords(db, ids[0], _axis);
    await seedChords(db, ids[1], times(12, 'C Em Dm F'));
    await seedChords(db, ids[2], '');
    final before = await repository().load();
    expect(before.songsWithChordsCount, 3);
    expect(before.waitingSongIds, {ids[0], ids[1], ids[2]});
    expect(before.namesBySongId, isEmpty, reason: 'not worked out is not the same as no name');
    expect(await namesAfterUpdate(), {
      ids[0]: {'axis'},
      ids[1]: <String>{},
    });
  });

  test('new chords of the same model take the old names away at once', () async {
    await seedChords(db, ids[0], _axis);
    await namesAfterUpdate();
    await seedChords(db, ids[0], _turnaround);
    expect(await db.select(db.songProgressionResults).get(), isEmpty);
    expect(await namesAfterUpdate(), {
      ids[0]: {'turnaround'},
    });
  });

  test('a song has the names of its fast and its detailed chords, whatever it shows', () async {
    await seedChords(db, ids[0], _axis);
    await seedChords(db, ids[0], _turnaround, model: ChordModel.detailed);
    await seedChords(db, ids[1], _axis);
    await seedChords(db, ids[1], times(12, 'C Em Dm F'), model: ChordModel.detailed);
    await seedChords(db, ids[2], _axis);
    await seedChords(db, ids[2], _axis, model: ChordModel.detailed);
    await seedChords(db, ids[3], '');
    await seedChords(db, ids[3], _turnaround, model: ChordModel.detailed);
    final expected = {
      ids[0]: {'axis', 'turnaround'},
      ids[1]: {'axis'},
      ids[2]: {'axis'},
      ids[3]: {'turnaround'},
    };
    expect(await namesAfterUpdate(), expected);
    expect((await repository().load()).songCountsByName, {'axis': 3, 'turnaround': 2});
    await db.chordQueries.savePick(ids[0], ChordModel.fast);
    expect(await namesAfterUpdate(), expected);
  });

  test('chords the app no longer shows and missing songs do not count', () async {
    await seedChords(db, ids[0], _axis, songDurationMs: 100000);
    await seedChords(db, ids[1], _axis, modelVersion: 0);
    await seedChords(db, ids[2], _axis);
    await db.customStatement('UPDATE songs SET is_missing = 1 WHERE id = ${ids[2]}');
    expect(await namesAfterUpdate(), isEmpty);
  });

  test('other names or numbers work everything out again', () async {
    await seedChords(db, ids[0], _axis);
    await namesAfterUpdate();
    final renamed = [
      for (final known in realKnownProgressions)
        KnownProgression(
          name: known.name == 'axis' ? 'pop' : known.name,
          group: known.group,
          steps: known.steps,
          hasUsualName: known.hasUsualName,
          isChain: known.isChain,
          bars: known.bars,
        ),
    ];
    final other = repository(known: renamed);
    expect((await other.load()).waitingSongIds, {ids[0]});
    await other.bringUpToDate();
    expect((await other.load()).namesBySongId[ids[0]], {'pop'});
    expect(await db.select(db.songProgressionResults).get(), hasLength(1));
    const strict = ChordProgressionTuning(minShare: 0.9);
    expect((await repository(tuning: strict).load()).waitingSongIds, {ids[0]});
  });

  test(
    'a song that can not be worked through counts as one without chords and stops no other',
    () async {
      await seedChords(db, ids[0], _axis);
      await seedChords(db, ids[1], _axis);
      final broken = repository(known: [_ThrowsOnce(), ...realKnownProgressions]);
      await broken.bringUpToDate();
      final loaded = await broken.load();
      expect(loaded.namesBySongId, {
        ids[1]: {'axis'},
      });
      expect(loaded.waitingSongIds, isEmpty, reason: 'nothing waits for it');
      expect(loaded.songsWithChordsCount, 1, reason: 'it can not match');
      final library = SmartLibrary(
        songs: await db.songQueries.watchLibrarySongs().first,
        labels: SmartLibrary.empty.labels,
        factsBySongId: const {},
        progressions: loaded,
      );
      List<int> matches(SmartOp op, String name) => songIdsMatchingSmartRules([
        SmartRule(field: SmartField.progression, op: op, values: [name]),
      ], library);
      expect(matches(SmartOp.isAny, 'axis'), [ids[1]]);
      expect(matches(SmartOp.isNot, 'turnaround'), [ids[1]]);
    },
  );

  test('a change that gives the same progressions is not sent again', () async {
    await seedChords(db, ids[0], _axis);
    await repository().bringUpToDate();
    final seen = <LibraryProgressions>[];
    final subscription = repository().watch(const []).listen(seen.add);
    addTearDown(subscription.cancel);
    Future<void> hideSong(int id) async {
      await db.customUpdate('UPDATE songs SET is_missing = 1 WHERE id = $id', updates: {db.songs});
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }

    await Future<void>.delayed(const Duration(milliseconds: 100));
    await db.chordQueries.savePick(ids[0], ChordModel.fast);
    await hideSong(ids[3]);
    expect(seen, hasLength(1));
    await hideSong(ids[0]);
    expect(seen, hasLength(2));
  });

  test('another group does not work anything out again', () {
    final regrouped = [
      for (final known in realKnownProgressions)
        KnownProgression(
          name: known.name,
          group: ProgressionGroup.values.firstWhere((group) => group != known.group),
          steps: known.steps,
          hasUsualName: known.hasUsualName,
          isChain: known.isChain,
          bars: known.bars,
        ),
    ];
    final key = progressionRulesKey(realKnownProgressions, _tuning);
    expect(progressionRulesKey(regrouped, _tuning), key);
    expect(progressionRulesKey(realKnownProgressions.skip(1).toList(), _tuning), isNot(key));
    for (final other in const [
      ChordProgressionTuning(phraseMinRounds: 5),
      ChordProgressionTuning(phraseMinShare: 0.3),
      ChordProgressionTuning(longPhraseMinShare: 0.2),
    ]) {
      expect(progressionRulesKey(realKnownProgressions, other), isNot(key));
    }
  });

  test('names of chords that were replaced meanwhile are not saved', () async {
    await seedChords(db, ids[0], _axis);
    final old = await db.savedChordTexts([ids[0]]);
    await seedChords(db, ids[0], _turnaround);
    await db.saveProgressions([
      (old.single, {'axis'}),
    ], progressionRulesKey(realKnownProgressions, _tuning));
    expect(await db.select(db.songProgressionResults).get(), isEmpty);
  });

  test('the provider follows new chords by itself', () async {
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        knownProgressionsProvider.overrideWithValue(realKnownProgressions),
        chordsSettingsProvider.overrideWith(_FastSetting.new),
      ],
    );
    addTearDown(container.dispose);
    LibraryProgressions? seen;
    container.listen(libraryProgressionsProvider, (_, next) => seen = next.value);
    Future<void> waitFor(Map<int, Set<String>> names) async {
      for (var i = 0; i < 200; i++) {
        if (seen?.waitingSongIds.isEmpty == true && '${seen!.namesBySongId}' == '$names') return;
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
      fail('Still ${seen?.namesBySongId}, not $names');
    }

    await waitFor({});
    await seedChords(db, ids[0], _axis);
    await waitFor({
      ids[0]: {'axis'},
    });
    await seedChords(db, ids[0], _turnaround);
    await waitFor({
      ids[0]: {'turnaround'},
    });
  });

  test('the songs of a progression are those that its count counts', () {
    const library = LibraryProgressions(
      namesBySongId: {
        1: {'axis', 'turnaround'},
        2: {},
        3: {'axis'},
      },
      waitingSongIds: {3, 4},
    );
    expect(library.songIdsWith('axis'), [1, 3]);
    expect(library.songIdsWith('turnaround'), [1]);
    expect(library.songIdsWith('lament'), isEmpty);
    for (final MapEntry(key: id, value: count) in library.songCountsByName.entries) {
      expect(library.songIdsWith(id), hasLength(count));
    }
  });
}
