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
import '../chords/shown_chords.dart';
import '../now_playing_view_model.dart';
import 'lyric_chord_names.dart';
import 'lyric_chords.dart';
import 'lyric_line_view.dart';
import 'lyrics_edge_fade.dart';
import 'lyrics_position.dart';

/// Synced lyrics (spec §4.10 Lyrics view, §6.18): the current line lit and kept at 42% of the
/// height, karaoke word fill, instrumental gaps, tap a line to seek. Following the song pauses
/// for a while after the user scrolls.
///
/// The position moves on every frame between the player's 500 ms updates ([FollowedPosition]: a
/// steady clock that the updates only nudge), with a ticker that runs only while the song plays (and, through
/// [TickerMode], only while the page shows).
/// Give it a key per lyrics, so new lyrics start a fresh view.
class SyncedLyricsView extends ConsumerStatefulWidget {
  const SyncedLyricsView({
    super.key,
    required this.lyrics,
    required this.showsTranslation,
    required this.isKaraokeOn,
    this.chords,
  });

  final SyncedLyrics lyrics;
  final bool showsTranslation;
  final bool isKaraokeOn;

  /// "With chords"; null: without.
  final ShownChords? chords;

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

  final FollowedPosition _followed = FollowedPosition();

  /// The ticker's time of its last frame, and that frame's raw time stamp (null until the started
  /// ticker's first frame).
  Duration _elapsed = Duration.zero;
  int? _frameStampUs;
  int _durationMs = 0;

  /// When the user last scrolled the lyrics, on the frame clock; null: not since the last seek.
  Duration? _lastUserScroll;
  bool _hasPlacedFirstLine = false;

  /// The chord playing now, and the chords of each line; worked out again for another song's length
  /// or chords.
  final ValueNotifier<int> _chordIndex = ValueNotifier(-1);
  List<LyricLineChords>? _lineChords;

  List<LyricLineChords>? _findLineChords() {
    final timeline = widget.chords?.timeline;
    if (timeline == null) return null;
    return _lineChords ??= [
      for (final line in _lines)
        chordsInLine(
          line,
          timeline,
          endMs: line.endMs ?? timeline.timeOfBeat(timeline.beatCount).inMilliseconds,
        ),
    ];
  }

  @override
  void didUpdateWidget(SyncedLyricsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.chords?.timeline == widget.chords?.timeline) return;
    _lineChords = null;
    _updateChord();
    // The lines have new heights.
    _followCurrentLine(isAnimated: false);
  }

  void _updateChord() => _chordIndex.value =
      widget.chords?.timeline.indexAt(Duration(milliseconds: _position.value)) ?? -1;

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
    _chordIndex.dispose();
    super.dispose();
  }

  void _onPlayerState(PlayerState state) {
    _durationMs = state.durationMs;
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
    _updatePosition();
  }

  void _onTick(Duration elapsed) {
    _elapsed = elapsed;
    _frameStampUs = SchedulerBinding.instance.currentSystemFrameTimeStamp.inMicroseconds;
    _updatePosition();
  }

  void _updatePosition() {
    final positionMs = _followed.positionAt(_elapsed, speed: ref.read(speedPitchProvider).speed);
    _position.value = positionMs;
    _updateChord();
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
    _followed.jumpTo(targetMs, _elapsed);
    _lastUserScroll = null;
    _updatePosition();
    _followCurrentLine(isAnimated: true);
  }

  @override
  Widget build(BuildContext context) {
    final lineChords = _findLineChords();
    final withChords = widget.chords == null
        ? null
        : LyricsWithChords(chords: widget.chords!, chordIndex: _chordIndex);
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, line) in _lines.indexed)
                      _PlacedLine(
                        key: _lineKeys[index],
                        index: index,
                        currentIndex: _currentIndex,
                        builder: (place) => LyricLineView(
                          line: line,
                          place: place,
                          position: _position,
                          songDurationMs: _durationMs,
                          showsTranslation: widget.showsTranslation,
                          isKaraokeOn: widget.isKaraokeOn,
                          withChords: withChords,
                          lineChords: lineChords?[index],
                          onTap: () => _seekTo(line),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
    );
  }
}

/// Builds one line again only when its own place changes: with a line change that is two lines, not
/// all of them.
class _PlacedLine extends StatefulWidget {
  const _PlacedLine({
    super.key,
    required this.index,
    required this.currentIndex,
    required this.builder,
  });

  final int index;
  final ValueNotifier<int> currentIndex;
  final Widget Function(LyricLinePlace place) builder;

  @override
  State<_PlacedLine> createState() => _PlacedLineState();
}

class _PlacedLineState extends State<_PlacedLine> {
  late LyricLinePlace _place = _placeNow();

  LyricLinePlace _placeNow() {
    final currentIndex = widget.currentIndex.value;
    return widget.index == currentIndex
        ? LyricLinePlace.current
        : widget.index < currentIndex
        ? LyricLinePlace.past
        : LyricLinePlace.upcoming;
  }

  @override
  void initState() {
    super.initState();
    widget.currentIndex.addListener(_onCurrentIndex);
  }

  @override
  void dispose() {
    widget.currentIndex.removeListener(_onCurrentIndex);
    super.dispose();
  }

  void _onCurrentIndex() {
    final place = _placeNow();
    if (place != _place) setState(() => _place = place);
  }

  @override
  Widget build(BuildContext context) => widget.builder(_place);
}
