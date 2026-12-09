import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/chords/chord_timeline.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../platform/models.dart' show PlayerState;
import '../lyrics/lyrics_position.dart';
import '../now_playing_view_model.dart';

/// Where the song is, for the styles of the chords view.
abstract interface class SongFollower {
  /// Moves on every frame while the song plays.
  ValueListenable<Duration> get position;

  /// The index in [ChordTimeline.items] of the chord playing now.
  ValueListenable<int> get chordIndex;
  ValueListenable<bool> get isPlaying;

  void jumpTo(TimelineChord item);

  /// For a place inside a chord.
  void jumpToPosition(Duration position);
}

/// Follows the song for the style built by [builder]. The ticker runs only while the song plays and
/// the page shows. Give it a key per [timeline].
class SongFollowerScope extends ConsumerStatefulWidget {
  const SongFollowerScope({super.key, required this.timeline, required this.builder});

  final ChordTimeline timeline;
  final Widget Function(BuildContext context, SongFollower song) builder;

  @override
  ConsumerState<SongFollowerScope> createState() => _SongFollowerScopeState();
}

class _SongFollowerScopeState extends ConsumerState<SongFollowerScope>
    with SingleTickerProviderStateMixin
    implements SongFollower {
  /// A jump lands this far inside the chord or beat, so that rounding never shows the one before.
  static const Duration _intoChord = Duration(milliseconds: 10);

  late final Ticker _ticker = createTicker(_onTick);

  @override
  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  @override
  final ValueNotifier<int> chordIndex = ValueNotifier(0);
  @override
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);

  Duration _elapsed = Duration.zero;
  Duration _anchorElapsed = Duration.zero;
  int _anchorPositionMs = 0;
  int _durationMs = 0;

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      nowPlayingPlayerStateProvider,
      (_, next) => next.whenData(_onPlayerState),
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    position.dispose();
    chordIndex.dispose();
    isPlaying.dispose();
    super.dispose();
  }

  void _onPlayerState(PlayerState state) {
    _anchorPositionMs = state.positionMs;
    _durationMs = state.durationMs;
    if (state.isPlaying && !_ticker.isActive) {
      _elapsed = Duration.zero; // A started ticker counts from zero again.
      _ticker.start();
    } else if (!state.isPlaying && _ticker.isActive) {
      _ticker.stop();
    }
    _anchorElapsed = _elapsed;
    isPlaying.value = state.isPlaying;
    _update();
  }

  void _onTick(Duration elapsed) {
    _elapsed = elapsed;
    _update();
  }

  void _update() {
    position.value = Duration(
      milliseconds: estimatedPositionMs(
        positionMs: _anchorPositionMs,
        isPlaying: isPlaying.value,
        sinceUpdate: _elapsed - _anchorElapsed,
        speed: ref.read(speedPitchProvider).speed,
        durationMs: _durationMs,
      ),
    );
    chordIndex.value = widget.timeline.indexAt(position.value);
  }

  @override
  void jumpTo(TimelineChord item) => jumpToPosition(item.chord.start);

  @override
  void jumpToPosition(Duration position) {
    final target = position + _intoChord;
    ref.read(nowPlayingActionsProvider).seekTo(target);
    // Show it at once; the player's next update confirms it.
    _anchorPositionMs = target.inMilliseconds;
    _anchorElapsed = _elapsed;
    _update();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, this);
}
