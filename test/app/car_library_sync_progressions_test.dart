import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/car/car_library_sync.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/chords/library_progressions_repository.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/platform/fake_car_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/chords/library_progressions_kit.dart';
import '../data/chords/progression_test_kit.dart';
import '../data/test_kit.dart';

class _FastSetting extends ChordsSettingsController {
  @override
  ChordsSettings build() => const ChordsSettings();
}

/// Waits for the test; while broken, each try takes some time and fails, as with a full storage.
class _SlowRepository extends LibraryProgressionsRepository {
  _SlowRepository(AppDatabase db)
    : super(db, realKnownProgressions, const ChordProgressionTuning());

  final Completer<void> mayWork = Completer();
  bool isBroken = false;
  int runs = 0;

  @override
  Future<void> bringUpToDate() async {
    runs++;
    await mayWork.future;
    if (isBroken) {
      await Future<void>.delayed(const Duration(milliseconds: 60));
      throw StateError('broken');
    }
    await super.bringUpToDate();
  }
}

/// The car's smart playlists while the chord progressions of some songs are not worked out.
void main() {
  late AppDatabase db;
  late List<int> ids;
  late _SlowRepository repository;
  late FakeCarService car;
  late ProviderContainer container;

  setUp(() async {
    db = inMemoryDatabase();
    ids = await seedSongs(db, [for (var i = 1; i <= 3; i++) scannedSong(i)]);
    await seedChords(db, ids[0], times(12, 'C G Am F'));
    repository = _SlowRepository(db);
    car = FakeCarService();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        tuningProvider.overrideWithValue(const Tuning(car: CarTuning(snapshotDelayMs: 40))),
        carServiceProvider.overrideWithValue(car),
        aiEnabledProvider.overrideWithValue(true),
        chordsSettingsProvider.overrideWith(_FastSetting.new),
        libraryProgressionsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    final playlists = container.read(smartPlaylistRepositoryProvider);
    await playlists.create('Axis', const [
      SmartRule(field: SmartField.progression, op: SmartOp.isAny, values: ['axis']),
    ]);
    await playlists.create('Artist', const [
      SmartRule(field: SmartField.artist, op: SmartOp.isNot, values: ['Nobody']),
    ]);
  });

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 700));

  List<Map<String, Object?>> lists(String snapshot, String key) =>
      ((jsonDecode(snapshot) as Map<String, Object?>)[key]! as List).cast();

  /// Every list sent of the smart playlist "Axis"; null: the car keeps its last one.
  List<Object?> axisLists() => [
    for (final snapshot in car.sentSnapshots)
      lists(snapshot, 'smartPlaylists').firstWhere((list) => list['name'] == 'Axis')['songIds'],
  ];

  test(
    'a failure that stays is not tried again and again, and other changes still go out',
    () async {
      repository
        ..isBroken = true
        ..mayWork.complete();
      // As the main shell does.
      container.read(carLibrarySyncProvider);
      await settle();
      final runs = repository.runs;
      final sent = car.sentSnapshots.length;
      expect(sent, greaterThan(0));
      await settle();
      expect(repository.runs, runs);
      expect(car.sentSnapshots, hasLength(sent));

      await container.read(playlistRepositoryProvider).create('Added meanwhile');
      await settle();
      expect(lists(car.sentSnapshots.last, 'playlists').single['name'], 'Added meanwhile');
      expect(lists(car.sentSnapshots.last, 'smartPlaylists').last['songIds'], hasLength(3));
      expect(axisLists().toSet(), {null}, reason: 'no incomplete list');
      expect(repository.runs, runs);
    },
  );

  test('while the names are worked out other changes go out, and then the whole list', () async {
    container.read(carLibrarySyncProvider);
    await container.read(playlistRepositoryProvider).create('Added meanwhile');
    await settle();
    expect(lists(car.sentSnapshots.last, 'playlists'), hasLength(1));
    expect(axisLists().toSet(), {null});
    repository.mayWork.complete();
    await settle();
    expect(axisLists().last, [ids[0]]);
    expect(axisLists().nonNulls, hasLength(1));
  });

  test('a list by a common loop without a usual name goes out too', () async {
    await seedChords(db, ids[1], times(12, 'G C F Am'));
    await container.read(smartPlaylistRepositoryProvider).create('Loop', const [
      SmartRule(field: SmartField.progression, op: SmartOp.isAny, values: ['loop-1-4-6m-5']),
    ]);
    repository.mayWork.complete();
    container.read(carLibrarySyncProvider);
    await settle();
    final loop = lists(
      car.sentSnapshots.last,
      'smartPlaylists',
    ).firstWhere((list) => list['name'] == 'Loop');
    expect(loop['songIds'], [ids[1]]);
  });
}
