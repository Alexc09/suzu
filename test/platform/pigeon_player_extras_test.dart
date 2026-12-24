import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/now_playing_extras_service.dart';
import 'package:music_player/platform/pigeon_player_service.dart';

/// Records what the app sends for the notification, the lock screen and the widgets.
class _HostApi extends pg.PlayerHostApi {
  final List<(int?, bool, pg.ExtrasShuffle, pg.ExtrasShuffle)> extras = [];
  final List<(List<int>, List<int>, String, int?, String, List<int>, List<int>)> colours = [];
  String? openRequest;
  pg.ServiceQueueReplacement? queueReplacement;

  @override
  Future<pg.ServiceQueueReplacement?> takeQueueReplacement() async {
    final replacement = queueReplacement;
    queueReplacement = null;
    return replacement;
  }

  @override
  Future<void> setNowPlayingExtras(
    int? songId,
    bool isFavourite,
    pg.ExtrasShuffle shuffle,
    pg.ExtrasShuffle shuffleAfterTap,
  ) async => extras.add((songId, isFavourite, shuffle, shuffleAfterTap));

  @override
  Future<void> setWidgetColours(
    List<int> light,
    List<int> dark,
    String themeMode,
    int? songId,
    String songStyle,
    List<int> ownLight,
    List<int> ownDark,
  ) async => colours.add((light, dark, themeMode, songId, songStyle, ownLight, ownDark));

  @override
  Future<String?> takeOpenRequest() async {
    final request = openRequest;
    openRequest = null;
    return request;
  }
}

/// The service's sleep timer, as Kotlin answers.
class _SleepTimerApi extends pg.SleepTimerHostApi {
  pg.SleepTimerData timer = pg.SleepTimerData(
    kind: pg.SleepTimerKind.off,
    minutes: 0,
    remainingMs: 0,
  );
  final List<String> calls = [];

  @override
  Future<pg.SleepTimerData> getSleepTimer() async => timer;

  @override
  Future<void> startSleepTimer(int minutes) async => calls.add('$minutes minutes');

  @override
  Future<void> startSleepTimerAtEndOfSong() async => calls.add('end of song');

  @override
  Future<void> turnOffSleepTimer() async => calls.add('off');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _HostApi host;
  late _SleepTimerApi sleepTimerApi;
  late PigeonPlayerService player;

  setUp(() {
    host = _HostApi();
    sleepTimerApi = _SleepTimerApi();
    player = PigeonPlayerService(
      hostApi: host,
      queueEditApi: pg.QueueEditHostApi(),
      sleepTimerApi: sleepTimerApi,
    );
  });

  tearDown(() => player.dispose());

  /// What Kotlin's `PlayerEvents` does: a message on the event's Pigeon channel.
  Future<void> kotlinSends(String event, List<Object?> arguments, {String api = 'PlayerEvents'}) {
    final done = Completer<void>();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'dev.flutter.pigeon.music_player.$api.$event',
      pg.PlayerEvents.pigeonChannelCodec.encodeMessage(arguments),
      (_) => done.complete(),
    );
    return done.future;
  }

  test('the app state and widget colours go over the bridge as sent', () async {
    final service = PlayerBackedNowPlayingExtrasService(player);
    await service.setState(
      songId: 7,
      isFavourite: true,
      shuffle: ShuffleKind.random,
      shuffleAfterTap: ShuffleKind.similarity,
    );
    await service.setState(
      songId: null,
      isFavourite: false,
      shuffle: ShuffleKind.off,
      shuffleAfterTap: ShuffleKind.random,
    );
    await service.setColours(
      light: [1, 2],
      dark: [3, 4],
      themeMode: 'DARK',
      songId: 7,
      songStyle: WidgetSongStyle.pastel,
      ownLight: [5],
      ownDark: [6],
    );
    expect(host.extras, [
      (7, true, pg.ExtrasShuffle.random, pg.ExtrasShuffle.similarity),
      (null, false, pg.ExtrasShuffle.off, pg.ExtrasShuffle.random),
    ]);
    expect(host.colours.single.$1, [1, 2]);
    expect(host.colours.single.$2, [3, 4]);
    expect(host.colours.single.$3, 'DARK');
    expect(host.colours.single.$4, 7);
    expect(host.colours.single.$5, 'PASTEL', reason: 'a name of Kotlin\'s SongColourStyle');
    expect(host.colours.single.$6, [5]);
    expect(host.colours.single.$7, [6]);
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

  test('a queue the service replaced while the app runs reaches the queueChanges stream', () async {
    final changes = <ServiceQueueChange>[];
    player.queueChanges.listen(changes.add);
    await kotlinSends('onQueueReplacedByService', [
      pg.ServiceQueueReplacement(songIds: [3, 1, 2], source: 'widgetShuffleAll'),
    ]);
    await kotlinSends('onQueueReplacedByService', [
      pg.ServiceQueueReplacement(songIds: [5], source: 'carShuffleAll'),
    ]);
    await kotlinSends('onQueueReplacedByService', [
      pg.ServiceQueueReplacement(
        songIds: [5, 6],
        source: 'carList',
        listKind: 'playlist',
        listId: 9,
        listName: 'Road trip',
      ),
    ]);
    // A source this app version does not know is dropped.
    await kotlinSends('onQueueReplacedByService', [
      pg.ServiceQueueReplacement(songIds: [9], source: 'somethingNew'),
    ]);
    expect(changes, [
      const ServiceQueueChange(songIds: [3, 1, 2], source: ServiceQueueSource.widgetShuffleAll),
      const ServiceQueueChange(songIds: [5], source: ServiceQueueSource.carShuffleAll),
      const ServiceQueueChange(
        songIds: [5, 6],
        source: ServiceQueueSource.carList,
        list: (source: ListSource.playlist, id: 9, name: 'Road trip'),
      ),
    ]);
  });

  test('a queue replaced before anybody listens is there at start-up', () async {
    await kotlinSends('onQueueReplacedByService', [
      pg.ServiceQueueReplacement(songIds: [5], source: 'carShuffleAll'),
    ]);
    expect(
      await player.takeQueueChange(),
      const ServiceQueueChange(songIds: [5], source: ServiceQueueSource.carShuffleAll),
    );
    expect(await player.takeQueueChange(), isNull);
  });

  test('a queue replaced while the app was closed is taken once at start-up', () async {
    host.queueReplacement = pg.ServiceQueueReplacement(songIds: [4, 2], source: 'carShuffleAll');
    expect(
      await player.takeQueueChange(),
      const ServiceQueueChange(songIds: [4, 2], source: ServiceQueueSource.carShuffleAll),
    );
    expect(await player.takeQueueChange(), isNull);
  });

  test('the sleep timer of the service: asked for, told of, started and turned off', () async {
    final told = <SleepTimerState>[];
    player.sleepTimers.listen(told.add);
    sleepTimerApi.timer = pg.SleepTimerData(
      kind: pg.SleepTimerKind.afterMinutes,
      minutes: 30,
      remainingMs: 22 * 60000,
    );
    final timer = await player.getSleepTimer() as SleepTimerAfterMinutes;
    expect(timer.minutes, 30);
    expect(timer.minutesLeft(DateTime.now()), 22);
    expect(player.sleepTimer, timer);

    await kotlinSends('onSleepTimerChanged', [
      pg.SleepTimerData(kind: pg.SleepTimerKind.endOfSong, minutes: 0, remainingMs: 0),
    ], api: 'SleepTimerEvents');
    expect(player.sleepTimer, const SleepTimerEndOfSong());
    expect(told, [timer, const SleepTimerEndOfSong()]);

    await player.startSleepTimer(15);
    await player.startSleepTimerAtEndOfSong();
    await player.turnOffSleepTimer();
    expect(sleepTimerApi.calls, ['15 minutes', 'end of song', 'off']);
  });
}
