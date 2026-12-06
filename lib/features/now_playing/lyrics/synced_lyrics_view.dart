import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_motion.dart';
import '../../../data/lyrics/lyrics_config.dart';
import '../../../data/lyrics/lyrics_models.dart';
import '../../../data/lyrics/lyrics_providers.dart';
import '../../../data/lyrics/lyrics_timing.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../platform/models.dart';
import '../now_playing_view_model.dart';
import 'lyric_line_view.dart';
import 'lyrics_edge_fade.dart';
import 'lyrics_position.dart';

/// Synced lyrics (spec §4.10 Lyrics view, §6.18): the current line lit and kept at 42% of the
/// height, karaoke word fill, instrumental gaps, tap a line to seek. Following the song pauses
/// for a while after the user scrolls.
///
/// The position moves on every frame between the player's 500 ms updates, with a ticker that
/// runs only while the song plays (and, through [TickerMode], only while the page shows).
/// Give it a key per lyrics, so new lyrics start a fresh view.
class SyncedLyricsView extends ConsumerStatefulWidget {
  const SyncedLyricsView({
    super.key,
    required this.lyrics,
    required this.showsTranslation,
    required this.isKaraokeOn,
  });

  final SyncedLyrics lyrics;
  final bool showsTranslation;
  final bool isKaraokeOn;

  @override
  ConsumerState<SyncedLyricsView> createState() => _SyncedLyricsViewState();
}

class _SyncedLyricsViewState extends ConsumerState<SyncedLyricsView>
    with SingleTickerProviderStateMixin {
  /// Space above the first line and below the last, as shares of the view's height, so the
  /// first and last lines can reach the 42% mark (design `.lyr-list`: 38cqh / 52cqh).
  static const double _topSpace = 0.38;
  static const double _bottomSpace = 0.52;

  late final Ticker _ticker = createTicker(_onTick);
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<int> _position = ValueNotifier(0);
  final ValueNotifier<int> _currentIndex = ValueNotifier(-1);
  late final List<GlobalKey> _lineKeys = [for (final _ in _lines) GlobalKey()];

  Duration _elapsed = Duration.zero;
  Duration _anchorElapsed = Duration.zero;
  int _anchorPositionMs = 0;
  bool _isPlaying = false;
  int _durationMs = 0;

  /// When the user last scrolled the lyrics, on the frame clock; null: not since the last seek.
  Duration? _lastUserScroll;
  bool _hasPlacedFirstLine = false;

  List<LyricLine> get _lines => widget.lyrics.lines;

  KaraokeConfig get _karaoke =>
      ref.read(lyricsConfigProvider).value?.karaoke ?? const KaraokeConfig();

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
    _scroll.dispose();
    _position.dispose();
    _currentIndex.dispose();
    super.dispose();
  }

  void _onPlayerState(PlayerState state) {
    _anchorPositionMs = state.positionMs;
    _durationMs = state.durationMs;
    _isPlaying = state.isPlaying;
    if (_isPlaying && !_ticker.isActive) {
      _elapsed = Duration.zero; // A started ticker counts from zero again.
      _ticker.start();
    } else if (!_isPlaying && _ticker.isActive) {
      _ticker.stop();
    }
    _anchorElapsed = _elapsed;
    _updatePosition();
  }

  void _onTick(Duration elapsed) {
    _elapsed = elapsed;
    _updatePosition();
  }

  void _updatePosition() {
    final positionMs = estimatedPositionMs(
      positionMs: _anchorPositionMs,
      isPlaying: _isPlaying,
      sinceUpdate: _elapsed - _anchorElapsed,
      speed: ref.read(speedPitchProvider).speed,
      durationMs: _durationMs,
    );
    _position.value = positionMs;
    final index = currentLineIndex(_lines, positionMs, karaoke: _karaoke);
    if (index != _currentIndex.value) {
      _currentIndex.value = index;
      _followCurrentLine(isAnimated: _hasPlacedFirstLine);
    }
  }

  /// Scrolls the current line to its height, unless the user scrolled a moment ago.
  void _followCurrentLine({required bool isAnimated}) {
    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    if (!isFollowingSong(
      now.inMilliseconds,
      _lastUserScroll?.inMilliseconds,
      karaoke: _karaoke,
    )) {
      return;
    }
    SchedulerBinding.instance.addPostFrameCallback((_) {
      final index = _currentIndex.value;
      if (!mounted ||
          !_scroll.hasClients ||
          index < 0 ||
          index >= _lineKeys.length) {
        return;
      }
      final box = _lineKeys[index].currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) return;
      final position = _scroll.position;
      final lineTop = RenderAbstractViewport.of(
        box,
      ).getOffsetToReveal(box, 0).offset;
      final target = followScrollOffset(
        lineTop: lineTop,
        lineHeight: box.size.height,
        viewHeight: position.viewportDimension,
        karaoke: _karaoke,
      ).clamp(position.minScrollExtent, position.maxScrollExtent);
      _hasPlacedFirstLine = true;
      if (isAnimated && !AppMotion.isReduced(context)) {
        _scroll.animateTo(
          target,
          duration: AppMotion.standard.settleDuration,
          curve: AppMotion.standard.curve,
        );
      } else {
        _scroll.jumpTo(target);
      }
    });
  }

  bool _onScroll(ScrollNotification notification) {
    final isUserDrag = switch (notification) {
      ScrollStartNotification(:final dragDetails) => dragDetails != null,
      ScrollUpdateNotification(:final dragDetails) => dragDetails != null,
      _ => false,
    };
    if (isUserDrag) {
      _lastUserScroll = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    }
    // The lyrics scroll on their own: a drag here never pulls Now playing down (spec §4.10).
    return true;
  }

  void _seekTo(LyricLine line) {
    final targetMs = seekTargetMs(line, karaoke: _karaoke);
    ref
        .read(nowPlayingActionsProvider)
        .seekTo(Duration(milliseconds: targetMs));
    // Show the tapped line at once; the player's next update confirms it.
    _anchorPositionMs = targetMs;
    _anchorElapsed = _elapsed;
    _lastUserScroll = null;
    _updatePosition();
    _followCurrentLine(isAnimated: true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasPlacedFirstLine) _followCurrentLine(isAnimated: false);
    return LayoutBuilder(
      builder: (context, constraints) =>
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: LyricsEdgeFade(
              child: SingleChildScrollView(
                controller: _scroll,
                // The pane runs to the screen's edges; the list keeps 16 at the sides
                // (design `.lyr-list { padding: 38cqh 16px 52cqh }`).
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.listSide,
                  constraints.maxHeight * _topSpace,
                  AppSpacing.listSide,
                  constraints.maxHeight * _bottomSpace,
                ),
                child: ValueListenableBuilder<int>(
                  valueListenable: _currentIndex,
                  builder: (context, currentIndex, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (index, line) in _lines.indexed)
                        LyricLineView(
                          key: _lineKeys[index],
                          line: line,
                          place: index == currentIndex
                              ? LyricLinePlace.current
                              : index < currentIndex
                              ? LyricLinePlace.past
                              : LyricLinePlace.upcoming,
                          position: _position,
                          songDurationMs: _durationMs,
                          showsTranslation: widget.showsTranslation,
                          isKaraokeOn: widget.isKaraokeOn,
                          onTap: () => _seekTo(line),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
    );
  }
}
