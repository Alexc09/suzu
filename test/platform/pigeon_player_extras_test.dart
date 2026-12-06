import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/now_playing_extras_service.dart';
import 'package:music_player/platform/pigeon_player_service.dart';

/// Records what the app sends for the notification, the lock screen and the widgets.
class _HostApi extends pg.PlayerHostApi {
  final List<(int?, bool, bool)> extras = [];
  final List<(List<int>, List<int>, String)> colours = [];
  String? openRequest;

  @override
  Future<void> setNowPlayingExtras(int? songId, bool isFavourite, bool isShuffleOn) async =>
      extras.add((songId, isFavourite, isShuffleOn));

  @override
  Future<void> setWidgetColours(List<int> light, List<int> dark, String themeMode) async =>
      colours.add((light, dark, themeMode));

  @override
  Future<String?> takeOpenRequest() async {
    final request = openRequest;
    openRequest = null;
    return request;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _HostApi host;
  late PigeonPlayerService player;

  setUp(() {
    host = _HostApi();
    player = PigeonPlayerService(hostApi: host, queueEditApi: pg.QueueEditHostApi());
  });

  tearDown(() => player.dispose());

  /// What Kotlin's `PlayerEvents` does: a message on the event's Pigeon channel.
  Future<void> kotlinSends(String event, List<Object?> arguments) {
    final done = Completer<void>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'dev.flutter.pigeon.music_player.PlayerEvents.$event',
      pg.PlayerEvents.pigeonChannelCodec.encodeMessage(arguments),
      (_) => done.complete(),
    );
    return done.future;
  }

  test('the app state and widget colours go over the bridge as sent', () async {
    final service = PlayerBackedNowPlayingExtrasService(player);
    await service.setState(songId: 7, isFavourite: true, isShuffleOn: false);
    await service.setState(songId: null, isFavourite: false, isShuffleOn: true);
    await service.setColours(light: [1, 2], dark: [3, 4], themeMode: 'DARK');
    expect(host.extras, [(7, true, false), (null, false, true)]);
    expect(host.colours.single.$1, [1, 2]);
    expect(host.colours.single.$2, [3, 4]);
    expect(host.colours.single.$3, 'DARK');
  });

  test('Like and Shuffle taps from Kotlin reach the taps stream', () async {
    final taps = <NowPlayingExtrasTap>[];
    PlayerBackedNowPlayingExtrasService(player).taps.listen(taps.add);
    await kotlinSends('onLikeTapped', [42]);
    await kotlinSends('onShuffleTapped', []);
    expect(taps, [const LikeTapped(42), const ShuffleTapped()]);
  });

  test('an open request from a widget is announced, and taken once', () async {
    var announced = 0;
    player.openRequests.listen((_) => announced++);
    host.openRequest = 'now_playing';
    await kotlinSends('onOpenRequested', []);
    expect(announced, 1);
    expect(await player.takeOpenRequest(), 'now_playing');
    expect(await player.takeOpenRequest(), isNull);
  });
}
