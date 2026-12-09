import 'dart:async';

import 'package:flutter/widgets.dart' hide RepeatMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/chords/chord_timeline.dart';
import 'package:music_player/data/playback/speed_pitch_controller.dart';
import 'package:music_player/features/now_playing/chords/song_follower.dart';
import 'package:music_player/features/now_playing/now_playing_view_model.dart';
import 'package:music_player/platform/models.dart';

import 'chords_test_kit.dart';

/// The speed is set, never read from the settings.
class _FixedSpeed extends SpeedPitchController {
  _FixedSpeed(this.speed);

  final double speed;

  @override
  SpeedPitch build() => SpeedPitch(speed: speed, pitchSemitones: 0);
}

PlayerState _state(int positionMs, {bool isPlaying = true}) => PlayerState(
  isPlaying: isPlaying,
  currentIndex: 0,
  currentSongId: 1,
  positionMs: positionMs,
  durationMs: 120000,
  bufferedMs: 120000,
  repeatMode: RepeatMode.off,
  queueSongIds: const [1],
);

void main() {
  late StreamController<PlayerState> states;
  late SongFollower song;

  Future<void> show(WidgetTester tester, {double speed = 1}) async {
    states = StreamController<PlayerState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nowPlayingPlayerStateProvider.overrideWith((ref) => states.stream),
          speedPitchProvider.overrideWith(() => _FixedSpeed(speed)),
        ],
        child: SongFollowerScope(
          timeline: ChordTimeline.of(usualChords, const Duration(minutes: 2))!,
          builder: (context, follower) {
            song = follower;
            return const SizedBox();
          },
        ),
      ),
    );
  }

  /// The player sends [state]; it arrives through a stream, a moment later.
  Future<void> send(WidgetTester tester, PlayerState state) async {
    states.add(state);
    await tester.pump();
    await tester.pump();
  }

  /// The position on each of [count] frames, 16 ms apart.
  Future<List<int>> frames(WidgetTester tester, int count) async => [
    for (var frame = 0; frame < count; frame++)
      await tester
          .pump(const Duration(milliseconds: 16))
          .then((_) => song.position.value.inMilliseconds),
  ];

  List<int> steps(int before, List<int> shown) => [
    for (final (index, position) in shown.indexed)
      position - (index == 0 ? before : shown[index - 1]),
  ];

  testWidgets('an update a little behind slows the strip down instead of moving it back', (
    tester,
  ) async {
    await show(tester);
    await send(tester, _state(10000));
    final before = await frames(tester, 30);
    expect(steps(before.first, before.skip(1).toList()), everyElement(16));

    // The player says 40 ms less than the strip shows.
    await send(tester, _state(before.last - 40));
    final after = await frames(tester, 30);
    expect(steps(before.last, after), everyElement(inInclusiveRange(8, 16)));
    expect(after.last, greaterThan(before.last));
    await states.close();
  });

  testWidgets('a seek and a pause jump at once', (tester) async {
    await show(tester);
    await send(tester, _state(10000));
    await frames(tester, 10);

    await send(tester, _state(50000));
    expect(song.position.value.inMilliseconds, 50000);

    await send(tester, _state(50120, isPlaying: false));
    expect(song.position.value.inMilliseconds, 50120);
    await states.close();
  });

  testWidgets('at 0.85× it moves on at that speed', (tester) async {
    await show(tester, speed: 0.85);
    await send(tester, _state(10000));
    final shown = await frames(tester, 26);
    expect(shown.last, closeTo(shown.first + 25 * 16 * 0.85, 1));
    expect(steps(shown.first, shown.skip(1).toList()), everyElement(inInclusiveRange(13, 14)));
    await states.close();
  });
}
