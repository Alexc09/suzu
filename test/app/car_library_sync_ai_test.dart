import 'dart:convert';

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

SmartPlaylistSongs _smart(int id, String name, List<SmartRule> rules) => SmartPlaylistSongs(
  playlist: SmartPlaylist(
    id: id,
    name: name,
    rules: rules,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
  songIds: const [],
);

/// The car's smart playlists with the AI features on and off: those with an AI rule are left out
/// while they are off.
void main() {
  late ProviderContainer container;
  late FakeCarService car;
  late int smartBuilds;

  setUp(() {
    final db = inMemoryDatabase();
    car = FakeCarService();
    smartBuilds = 0;
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        carServiceProvider.overrideWithValue(car),
        aiEnabledProvider.overrideWith((ref) => ref.watch(_aiFlag)),
        smartPlaylistSongsProvider.overrideWith((ref) async {
          smartBuilds++;
          return [
            _smart(1, 'Rated', const [
              SmartRule(field: SmartField.rating, op: SmartOp.isAny, values: ['rated']),
            ]),
            _smart(2, 'Relaxed', const [
              SmartRule(field: SmartField.mood, op: SmartOp.isAny, values: ['relaxed']),
            ]),
          ];
        }),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
  });

  Future<List<Object?>> sentNames() async {
    await container.read(carLibrarySyncProvider).sendNow();
    final snapshot = jsonDecode(car.sentSnapshots.last) as Map<String, Object?>;
    return [for (final p in snapshot['smartPlaylists']! as List) (p as Map)['name']];
  }

  test('with the AI features off only those without AI rules are sent', () async {
    expect(await sentNames(), ['Rated']);
  });

  test('with the AI features on all of them are sent', () async {
    container.read(_aiFlag.notifier).set(isOn: true);
    expect(await sentNames(), ['Rated', 'Relaxed']);
  });

  test('with the AI features off they are followed too', () async {
    container.listen(carLibrarySyncProvider, (_, _) {});
    await pumpEventQueue();
    expect(smartBuilds, greaterThan(0));
  });
}
