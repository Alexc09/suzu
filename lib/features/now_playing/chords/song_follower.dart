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

  /// Set by a style that can look ahead: the moment of the song it shows, null while it follows.
  abstract ValueGetter<Duration?>? lookedAt;

  /// Other chords took the place of the ones on screen: where the user was looking then. Only once.
  Duration? takeLookedAtBefore();
}

/// Follows the song for the style built by [builder]. The ticker runs only while the song plays and
/// the page shows. Another [timeline] of the same song is followed from the same moment; what
/// [builder] returns then starts anew.
class SongFollowerScope extends ConsumerStatefulWidget {
  const SongFollowerScope({super.key, required this.timeline, required this.builder});

  final ChordTimeline timeline;
  final Widget Function(BuildContext context, SongFollower song) builder;

  @override
  ConsumerState<SongFollowerScope> createState() => _SongFollowerScopeState();
}

class _SongFollowerScopeState extends ConsumerState<SongFollowerScope>
    with SingleTickerProviderStateMixin {
  /// A jump lands this far inside the chord or beat, so that rounding never shows the one before.
  static const Duration _intoChord = Duration(milliseconds: 10);

  late final Ticker _ticker = createTicker(_onTick);

  final ValueNotifier<Duration> position = ValueNotifier(Duration.zero);
  final ValueNotifier<bool> isPlaying = ValueNotifier(false);
  late _TimelineFollower _follower = _TimelineFollower(this, widget.timeline);

  final FollowedPosition _followed = FollowedPosition();

  /// The ticker's time of its last frame, and that frame's raw time stamp (null until the started
  /// ticker's first frame).
  Duration _elapsed = Duration.zero;
  int? _frameStampUs;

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
  void didUpdateWidget(SongFollowerScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.timeline, widget.timeline)) return;
    final old = _follower;
    _follower = _TimelineFollower(this, widget.timeline, lookedAtBefore: old.lookedAt?.call());
    // The old style still listens to it until the end of this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.chordIndex.dispose());
  }

  @override
  void dispose() {
    _ticker.dispose();
    position.dispose();
    _follower.chordIndex.dispose();
    isPlaying.dispose();
    super.dispose();
  }

  void _onPlayerState(PlayerState state) {
    if (state.isPlaying && !_ticker.isActive) {
      _elapsed = Duration.zero; // A started ticker counts from zero again.
      _frameStampUs = null;
      _ticker.start();
    } else if (!state.isPlaying && _ticker.isActive) {
      _ticker.stop();
    }
    _followed.update(
      positionMs: state.positionMs,
      isPlaying: state.isPlaying,
      at: positionReadTime(
        lastFrame: _elapsed,
        lastFrameStampUs: _frameStampUs,
        positionReadAtUs: state.positionAtUs,
      ),
      durationMs: state.durationMs,
      songId: state.currentSongId,
    );
    isPlaying.value = state.isPlaying;
    _update();
  }

  void _onTick(Duration elapsed) {
    _elapsed = elapsed;
    _frameStampUs = SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds;
    _update();
  }

  void _update() {
    position.value = Duration(
      milliseconds: _followed.positionAt(_elapsed, speed: ref.read(speedPitchProvider).speed),
    );
    _follower.update();
  }

  void jumpToPosition(Duration position) {
    final target = position + _intoChord;
    ref.read(nowPlayingActionsProvider).seekTo(target);
    // Show it at once; the player's next update confirms it.
    _followed.jumpTo(target.inMilliseconds, _elapsed);
    _update();
  }

  @override
  Widget build(BuildContext context) => KeyedSubtree(
    key: ObjectKey(_follower),
    child: Builder(builder: (context) => widget.builder(context, _follower)),
  );
}

/// The song on one timeline.
class _TimelineFollower implements SongFollower {
  _TimelineFollower(this._scope, this._timeline, {this._lookedAtBefore})
    : chordIndex = ValueNotifier(_timeline.indexAt(_scope.position.value));

  final _SongFollowerScopeState _scope;
  final ChordTimeline _timeline;
  Duration? _lookedAtBefore;

  @override
  final ValueNotifier<int> chordIndex;
  @override
  ValueGetter<Duration?>? lookedAt;

  @override
  ValueListenable<Duration> get position => _scope.position;
  @override
  ValueListenable<bool> get isPlaying => _scope.isPlaying;

  void update() => chordIndex.value = _timeline.indexAt(position.value);

  @override
  void jumpTo(TimelineChord item) => jumpToPosition(item.chord.start);

  @override
  void jumpToPosition(Duration position) => _scope.jumpToPosition(position);

  @override
  Duration? takeLookedAtBefore() {
    final before = _lookedAtBefore;
    _lookedAtBefore = null;
    return before;
  }
}
