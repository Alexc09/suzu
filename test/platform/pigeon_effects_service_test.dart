import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/fake_effects_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/pigeon_effects_service.dart';

class _Host extends pg.EffectsHostApi {
  pg.SoundEffects? kept;

  @override
  Future<pg.SoundEffects> getSoundEffects() async => kept!;

  @override
  Future<void> setSoundEffects(pg.SoundEffects effects) async => kept = effects;

  @override
  Future<bool> isSongMono() async => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every value goes to Kotlin and back', () async {
    final service = PigeonEffectsService(hostApi: _Host());
    addTearDown(service.dispose);
    for (final room in ReverbRoom.values) {
      final effects = SoundEffects(
        isOn: true,
        reverb: 1,
        room: room,
        delay: 2,
        chorus: 3,
        flanger: 4,
        lowerVocals: 5,
        stereoWidth: -6,
        lofi: 7,
      );
      await service.save(effects);
      expect(await service.read(), effects);
    }
  });

  test('a new listener gets the last mono answer at once', () async {
    final service = PigeonEffectsService(hostApi: _Host());
    addTearDown(service.dispose);
    await pumpEventQueue();
    expect(await service.isSongMono.first, isTrue);
  });

  test('the fake sends the last value first, then each change', () async {
    final service = FakeEffectsService()..playSong(isMono: true);
    final heard = <bool>[];
    service.isSongMono.listen(heard.add);
    await pumpEventQueue();
    service.playSong(isMono: false);
    await pumpEventQueue();
    expect(heard, [true, false]);
  });
}
