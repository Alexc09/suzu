import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/pigeon_sound_levels_service.dart';
import 'package:music_player/platform/providers.dart';

class _Host extends pg.SoundLevelsHostApi {
  final calls = <String>[];
  bool isBroken = false;

  @override
  Future<void> startSoundLevels() async {
    calls.add('start');
    if (isBroken) throw PlatformException(code: 'channel-error');
  }

  @override
  Future<void> stopSoundLevels() async => calls.add('stop');
}

/// What Kotlin's `SoundLevelsEvents` does.
Future<void> _sendFromKotlin(Float64List levels) =>
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'dev.flutter.pigeon.music_player.SoundLevelsEvents.onSoundLevels',
      pg.SoundLevelsEvents.pigeonChannelCodec.encodeMessage([levels]),
      (_) {},
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Kotlin measures from the first listener to the last, and its levels arrive', () async {
    final host = _Host();
    final service = PigeonSoundLevelsService(hostApi: host);
    expect(host.calls, isEmpty);
    final got = <List<double>>[];
    final one = service.levels.listen(got.add);
    final two = service.levels.listen((_) {});
    expect(host.calls, ['start']);
    await _sendFromKotlin(Float64List.fromList([0, 0.5, 1]));
    expect(got, [
      [0, 0.5, 1],
    ]);
    await one.cancel();
    expect(host.calls, ['start']);
    await two.cancel();
    expect(host.calls, ['start', 'stop']);
    service.levels.listen((_) {});
    service.dispose();
    expect(host.calls, ['start', 'stop', 'start', 'stop']);
  });

  test('a phone that cannot start it is no error', () async {
    final service = PigeonSoundLevelsService(hostApi: _Host()..isBroken = true);
    addTearDown(service.dispose);
    service.levels.listen((_) {});
    await pumpEventQueue();
  });

  test('only Android has levels', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      final container = ProviderContainer();
      final levels = container.read(soundLevelsServiceProvider).levels;
      expect(levels != null, platform == TargetPlatform.android, reason: '$platform');
      container.dispose();
    }
  });
}
