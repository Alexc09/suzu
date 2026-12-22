import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/car/car_library_sync.dart';
import 'package:music_player/app/wiring/start_up_scan.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/library_scan/library_scan_state.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/app/car/car_library_snapshot.dart';
import 'package:music_player/platform/fake_car_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../features/player_bar/player_test_kit.dart';

/// The playback service: it finds the saved songs only once the car's list has their new ids.
class _Service extends FakePlayerService {
  _Service(this._car);

  final FakeCarService _car;
  int askedCount = 0;

  @override
  Future<bool> restoreSavedQueue() async {
    askedCount++;
    return _car.sentSnapshots.isNotEmpty && await super.restoreSavedQueue();
  }
}

class _Scan extends LibraryScanViewModel {
  _Scan(this._meanwhile);

  final Future<void> Function() _meanwhile;

  @override
  LibraryScanState build() => const LibraryScanIdle();

  @override
  Future<void> scan() => _meanwhile();
}

void main() {
  late PlayerHarness h;
  late InMemorySettingsStore settings;

  setUp(() async {
    settings = InMemorySettingsStore();
    h = await PlayerHarness.start(
      overrides: [sharedSettingsStoreProvider.overrideWithValue(settings)],
    );
    addTearDown(h.dispose);
    await h.controller.playShuffled(
      h.songIds,
      listName: 'Road trip',
      kind: ShuffleKind.random,
      source: ListSource.playlist,
      listId: 4,
    );
    await h.player.pause();
    await pumpEventQueue();
  });

  /// The app opens after Android ended it and gave every file a new id.
  Future<(ProviderContainer, _Service)> openApp({
    bool isSaved = true,
    Future<void> Function(ProviderContainer container)? duringScan,
  }) async {
    final car = FakeCarService();
    final service = _Service(car);
    if (isSaved) {
      final before = h.player.state;
      service.savedQueue = (
        items: h.player.queue,
        index: before.currentIndex,
        positionMs: 61000,
        repeatMode: before.repeatMode,
      );
    }
    late final ProviderContainer container;
    container = ProviderContainer(
      overrides: [
        ...playerOverrides(h.db, service),
        sharedSettingsStoreProvider.overrideWithValue(settings),
        libraryScanProvider.overrideWith(() => _Scan(() async => duringScan?.call(container))),
        carLibrarySyncProvider.overrideWith(
          (ref) => CarLibrarySync(
            () async => const CarSnapshotInputs(
              songs: [],
              recentSongIds: [],
              favouriteSongIds: [],
              playlists: [],
              smartPlaylists: [],
              mixes: [],
              isAiOn: false,
              playRule: PlayTuning(),
              recentLimit: 50,
            ),
            car,
            const Duration(seconds: 2),
          ),
        ),
      ],
    );
    addTearDown(() {
      container.dispose();
      service.dispose();
    });
    container.read(playerControllerProvider.notifier);
    await pumpEventQueue();
    expect(service.state.hasQueue, isFalse, reason: 'its songs are not found yet');
    await container.read(startUpScanProvider)();
    await pumpEventQueue();
    return (container, service);
  }

  test('the last queue comes back paused after the scan, with its name and shuffle', () async {
    final (container, service) = await openApp();
    expect(service.state.queueSongIds, h.player.state.queueSongIds);
    expect(service.state.positionMs, 61000);
    expect(service.state.isPlaying, isFalse);
    final session = container.read(playerControllerProvider);
    expect(session.listName, 'Road trip');
    expect(session.listId, 4);
    expect(session.shuffleKind, ShuffleKind.random);
  });

  test('a list played during the scan stays', () async {
    final (container, service) = await openApp(
      duringScan: (container) => container.read(playerControllerProvider.notifier).playSongs([
        h.songIds[2],
      ], listName: 'Rainy Day Mix'),
    );
    expect(service.askedCount, 1, reason: 'only when the app opened');
    expect(service.state.queueSongIds, [h.songIds[2]]);
    expect(container.read(playerControllerProvider).listName, 'Rainy Day Mix');
  });

  test('a list played and emptied during the scan does not bring the old one back', () async {
    final (_, service) = await openApp(
      duringScan: (container) async {
        await container.read(playerControllerProvider.notifier).playSongs([
          h.songIds[2],
        ], listName: 'Rainy Day Mix');
        await container.read(playerServiceProvider).removeItem(0);
      },
    );
    expect(service.askedCount, 1);
    expect(service.state.hasQueue, isFalse);
  });

  test('nothing comes back after the user closed the app', () async {
    final (container, service) = await openApp(isSaved: false);
    expect(service.state.hasQueue, isFalse);
    expect(container.read(playerControllerProvider).listName, isNull);
  });
}
