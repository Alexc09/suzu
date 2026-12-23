import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/library_progressions.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/platform/models.dart' show ChordModel;

import 'chords/library_progressions_kit.dart';
import 'chords/progression_test_kit.dart';
import 'test_kit.dart';

class _FastSetting extends ChordsSettingsController {
  @override
  ChordsSettings build() => const ChordsSettings();
}

/// Works the names out only when the test says so.
class _HeldRepository extends LibraryProgressionsRepository {
  _HeldRepository(AppDatabase db)
    : super(db, realKnownProgressions, const ChordProgressionTuning());

  final Completer<void> mayWork = Completer();
  bool isBroken = false;
  int runs = 0;
  int watches = 0;

  @override
  Future<void> bringUpToDate() async {
    runs++;
    await mayWork.future;
    if (isBroken) throw StateError('broken');
    await super.bringUpToDate();
  }

  @override
  Stream<LibraryProgressions> watch(ChordModel setting, List<OwnProgression> own) {
    watches++;
    return super.watch(setting, own);
  }
}

final _once = FutureProvider<List<SmartPlaylistSongs>>(readSmartPlaylistsOnce);

/// Smart playlists while the names of some songs' chord progressions are not worked out yet, as after an
/// update of the app or a restored backup.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late _HeldRepository repository;
  late ProviderContainer container;

  SmartRule rule(SmartOp op) =>
      SmartRule(field: SmartField.progression, op: op, values: const ['axis']);

  /// Song 1 plays the axis progression, 2 the turnaround; 3 has no chords.
  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [for (var i = 1; i <= 3; i++) scannedSong(i)]);
    await seedChords(db, ids[0], times(12, 'C G Am F'));
    await seedChords(db, ids[1], times(12, 'C Am Dm G'));
    repository = _HeldRepository(db);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        chordsSettingsProvider.overrideWith(_FastSetting.new),
        libraryProgressionsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  Future<void> create(String name, SmartRule rule) =>
      container.read(smartPlaylistRepositoryProvider).create(name, [rule]);

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 300));

  /// Waits for what must come, however long a busy computer takes.
  Future<void> settleUntil(bool Function() hasCome) async {
    await settle();
    for (var i = 0; i < 200 && !hasCome(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  test('a waiting song matches neither "is" nor "is not", and both counts say "so far"', () async {
    await create('Is', rule(SmartOp.isAny));
    await create('Is not', rule(SmartOp.isNot));
    container.listen(smartPlaylistSongsProvider, (_, _) {});
    List<SmartPlaylistSongs> now() => container.read(smartPlaylistSongsProvider).value!;
    await settleUntil(() => container.read(smartPlaylistSongsProvider).hasValue);
    for (final playlist in now()) {
      expect(playlist.songIds, isEmpty, reason: playlist.playlist.name);
      expect(playlist.soFar, SmartSoFar.progressions);
      expect(playlist.waitingSongCount, 2);
    }
    repository.mayWork.complete();
    await settleUntil(() => !now().any((playlist) => playlist.isSoFar));
    expect(
      [for (final playlist in now()) playlist.songIds],
      [
        [ids[0]],
        [ids[1]],
      ],
    );
    expect(now().any((playlist) => playlist.isSoFar), isFalse);
  });

  test('what reads the songs once waits for the names', () async {
    await create('Is', rule(SmartOp.isAny));
    List<SmartPlaylistSongs>? read;
    container.listen(_once, (_, next) => read = next.value);
    await settle();
    expect(read, isNull);
    repository.mayWork.complete();
    await settleUntil(() => read != null);
    expect(read!.single.songIds, [ids[0]]);
    expect(read!.single.isSoFar, isFalse);
  });

  test('a rule on a common loop without a usual name has its songs, read once too', () async {
    await seedChords(db, ids[2], times(12, 'G C F Am'));
    await create(
      'Loop',
      const SmartRule(field: SmartField.progression, op: SmartOp.isAny, values: ['loop-1-4-6m-5']),
    );
    repository.mayWork.complete();
    List<SmartPlaylistSongs>? read;
    container.listen(_once, (_, next) => read = next.value);
    await settleUntil(() => read != null);
    expect(read!.single.songIds, [ids[2]]);
  });

  test('it does not wait when the work fails, and has it tried once more', () async {
    await create('Is', rule(SmartOp.isAny));
    repository
      ..isBroken = true
      ..mayWork.complete();
    SmartSoFar? soFarOf(AsyncValue<List<SmartPlaylistSongs>> playlists) =>
        playlists.value?.single.soFar;
    container.listen(smartPlaylistSongsProvider, (_, _) {});
    await settleUntil(
      () => soFarOf(container.read(smartPlaylistSongsProvider)) == SmartSoFar.progressionsFailed,
    );
    expect(
      container.read(smartPlaylistSongsProvider).value!.single.soFar,
      SmartSoFar.progressionsFailed,
    );
    final runsBefore = repository.runs;
    container.listen(_once, (_, _) {});
    await settleUntil(() => container.read(_once).hasValue);
    expect(container.read(_once).value!.single.soFar, SmartSoFar.progressionsFailed);
    expect(repository.runs, runsBefore + 1);

    repository.isBroken = false;
    container.invalidate(_once);
    await settleUntil(() => container.read(_once).value!.single.songIds.isNotEmpty);
    expect(container.read(_once).value!.single.songIds, [ids[0]]);
  });

  test('new chords reload no playlist without a progression rule', () async {
    repository.mayWork.complete();
    await create(
      'Artist A',
      const SmartRule(field: SmartField.artist, op: SmartOp.isAny, values: ['Artist A']),
    );
    var changes = 0;
    container.listen(smartPlaylistSongsProvider, (_, _) => changes++);
    await settleUntil(() => container.read(smartPlaylistSongsProvider).hasValue);
    changes = 0;
    await seedChords(db, ids[2], times(12, 'C G Am F'));
    await settle();
    expect(changes, 0);
    expect(repository.watches, 0, reason: 'nothing needs the progressions');
  });
}
