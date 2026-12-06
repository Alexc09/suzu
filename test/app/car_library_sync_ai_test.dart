import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/car/car_library_sync.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/platform/fake_car_service.dart';
import 'package:music_player/platform/providers.dart';

import '../data/test_kit.dart';

class _AiFlag extends Notifier<bool> {
  @override
  bool build() => false;

  void set({required bool isOn}) => state = isOn;
}

final _aiFlag = NotifierProvider<_AiFlag, bool>(_AiFlag.new);

/// The car sync follows the smart playlists only while the AI features are on: the car shows none
/// otherwise, and following them keeps every playlist's songs being worked out for nothing.
void main() {
  late ProviderContainer container;
  late int smartBuilds;

  setUp(() {
    smartBuilds = 0;
    final db = inMemoryDatabase();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        carServiceProvider.overrideWithValue(FakeCarService()),
        aiEnabledProvider.overrideWith((ref) => ref.watch(_aiFlag)),
        smartPlaylistSongsProvider.overrideWith((ref) async {
          smartBuilds++;
          return const [];
        }),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  test('with the AI features off the smart playlists are not worked out', () async {
    container.listen(carLibrarySyncProvider, (_, _) {});
    await settle();
    expect(smartBuilds, 0);
  });

  test('turning the AI features on starts following them', () async {
    container.listen(carLibrarySyncProvider, (_, _) {});
    await settle();
    expect(smartBuilds, 0);
    container.read(_aiFlag.notifier).set(isOn: true);
    await container.pump();
    await settle();
    expect(smartBuilds, greaterThan(0));
  });

  test('with the AI features on from the start they are followed', () async {
    container.read(_aiFlag.notifier).set(isOn: true);
    container.listen(carLibrarySyncProvider, (_, _) {});
    await settle();
    expect(smartBuilds, greaterThan(0));
  });
}
