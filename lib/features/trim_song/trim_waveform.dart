import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/providers.dart' show tuningProvider;
import '../../platform/providers.dart';
import '../../platform/trim_service.dart';
import 'trim_bubbles.dart';
import 'trim_handle_area.dart';
import 'trim_selection.dart';
import 'trim_strip.dart';
import 'trim_text.dart';
import 'trim_view_model.dart';
import 'trim_viewport.dart';
import 'trim_wave_touch.dart';
import 'trim_waveform_painters.dart';

/// The waveform's sides are this far from the page's, with room for the handles' tabs.
const double trimWaveSideMargin = 24;

/// The waveform's height and the space around it, which landscape makes smaller.
@immutable
class TrimWaveMeasures {
  const TrimWaveMeasures._({
    required this.height,
    required this.above,
    required this.axisGap,
    required this.zoomGap,
  });

  static const portrait = TrimWaveMeasures._(height: 140, above: 34, axisGap: 8, zoomGap: 2);
  static const landscape = TrimWaveMeasures._(height: 84, above: 32, axisGap: 4, zoomGap: -6);

  final double height;

  /// Room for the time bubbles.
  final double above;
  final double axisGap;

  /// Between the times and the zoom buttons; below zero they overlap (the buttons' boxes are
  /// bigger than their icons).
  final double zoomGap;
}

/// The waveform with its handles and playhead, the times of the part in view, and the zoom
/// buttons with the strip between them.
class TrimWaveform extends ConsumerStatefulWidget {
  const TrimWaveform({super.key, required this.songId, required this.measures});

  final int songId;
  final TrimWaveMeasures measures;

  @override
  ConsumerState<TrimWaveform> createState() => _TrimWaveformState();
}

class _TrimWaveformState extends ConsumerState<TrimWaveform> with TickerProviderStateMixin {
  late final TrimWaveTouch _touch = TrimWaveTouch(
    viewModel: _viewModel,
    readState: () => ref.read(trimSongViewModelProvider(widget.songId)),
    onDragChanged: _onDragChanged,
  );
  late final AnimationController _zoom;
  late final Ticker _edgeScroll;
  late final Ticker _playhead;

  /// Also used while the page closes, when `ref` is gone.
  late final TrimService _service;

  TrimZoomMove? _zoomMove;
  TrimDrag? _drag;
  Duration _lastEdgeFrame = Duration.zero;
  double _soundFromMs = 0;

  TrimSongViewModel get _viewModel => ref.read(trimSongViewModelProvider(widget.songId).notifier);

  @override
  void initState() {
    super.initState();
    _service = ref.read(trimServiceProvider);
    _zoom = AnimationController(vsync: this, duration: TrimZoomMove.length)
      ..addListener(_onZoomFrame);
    _edgeScroll = createTicker(_onEdgeFrame);
    _playhead = createTicker(_onPlayheadFrame);
  }

  @override
  void dispose() {
    _zoom.dispose();
    _edgeScroll.dispose();
    _playhead.dispose();
    super.dispose();
  }

  void _onDragChanged(TrimDrag? drag) {
    setState(() => _drag = drag);
    _edgeScroll.stop();
    if (drag == TrimDrag.start || drag == TrimDrag.end) {
      _lastEdgeFrame = Duration.zero;
      _edgeScroll.start();
    }
  }

  void _onEdgeFrame(Duration elapsed) {
    _touch.holdAtEdge(elapsed - _lastEdgeFrame);
    _lastEdgeFrame = elapsed;
  }

  void _startZoom({required bool isZoomingIn}) {
    _zoomMove = _viewModel.zoomMove(isZoomingIn: isZoomingIn);
    if (AppMotion.isReduced(context)) {
      _zoom.value = 1;
      _onZoomFrame();
    } else {
      _zoom.forward(from: 0);
    }
  }

  void _onZoomFrame() {
    final move = _zoomMove;
    if (move != null) _viewModel.show(move.at(Curves.easeOutCubic.transform(_zoom.value)));
  }

  /// A finger on the waveform or the strip takes over from a zoom that still moves.
  void _endZoom() {
    _zoomMove = null;
    _zoom.stop();
  }

  /// The preview player says when its sound starts; from then on the playhead runs by the clock.
  void _onSound(TrimPreviewMoment? sound) {
    _playhead.stop();
    if (sound == null || !sound.isPlaying) return;
    _soundFromMs = sound.positionMs.toDouble();
    _playhead.start();
  }

  void _onPlayheadFrame(Duration elapsed) {
    // Reduced motion: the playhead jumps once a second.
    final played = AppMotion.isReduced(context) ? Duration(seconds: elapsed.inSeconds) : elapsed;
    _viewModel.movePlayhead(
      _soundFromMs + played.inMicroseconds / Duration.microsecondsPerMillisecond,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      trimSongViewModelProvider(widget.songId).select((state) => state.sound),
      (_, sound) => _onSound(sound),
    );
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(trimSongViewModelProvider(widget.songId));
    final viewport = state.viewport!;
    final measures = widget.measures;
    final axisStyle = TrimText.axis.copyWith(color: context.colors.onSurfaceVariant);
    final localeName = AppLocalizations.of(context).localeName;
    // Time runs from left to right in every language.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: measures.above - TrimWaveTouch.handleOverhang),
          TrimHandleArea(
            onChanged: (area) => unawaited(_service.setHandleArea(area)),
            child: _touchArea(state),
          ),
          SizedBox(height: measures.axisGap - _overhangBelow),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: trimWaveSideMargin),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [
                Text(viewport.formatTime(viewport.fromMs, localeName), style: axisStyle),
                Text(viewport.formatTime(viewport.toMs, localeName), style: axisStyle),
              ],
            ),
          ),
          SizedBox(
            height: AppSizes.iconButton + measures.zoomGap,
            child: OverflowBox(
              alignment: Alignment.bottomCenter,
              minHeight: AppSizes.iconButton,
              maxHeight: AppSizes.iconButton,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _zoomRowMargin),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: l10n.trimSongZoomOut,
                      onPressed: viewport.isZoomed ? () => _startZoom(isZoomingIn: false) : null,
                      icon: const Icon(AppIcons.zoomOut),
                    ),
                    const SizedBox(width: _zoomGap),
                    Expanded(
                      child: TrimStrip(
                        bars: state.bars!,
                        selection: state.selection!,
                        viewport: viewport,
                        onTouched: _endZoom,
                        onScrolled: _viewModel.showByHand,
                      ),
                    ),
                    const SizedBox(width: _zoomGap),
                    IconButton(
                      tooltip: l10n.trimSongZoomIn,
                      onPressed: viewport.canZoomIn ? () => _startZoom(isZoomingIn: true) : null,
                      icon: const Icon(AppIcons.zoomIn),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const double _zoomRowMargin = 10;
  static const double _zoomGap = 4;

  /// The handles' touch area below the waveform ends where the times begin.
  double get _overhangBelow => math.min(TrimWaveTouch.handleOverhang, widget.measures.axisGap);

  /// The waveform and the space around it that belongs to the handles.
  Widget _touchArea(TrimSongState state) {
    const inset = Offset(trimWaveSideMargin, TrimWaveTouch.handleOverhang);
    return SizedBox(
      height: widget.measures.height + inset.dy + _overhangBelow,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          TouchAreaRecognizer: GestureRecognizerFactoryWithHandlers<TouchAreaRecognizer>(
            TouchAreaRecognizer.new,
            (recognizer) => recognizer
              ..takes = ((at) => _touch.takes(at - inset))
              ..onDown = (pointer, at) {
                _endZoom();
                _touch.down(pointer, at - inset);
              }
              ..onMove = ((pointer, at) => _touch.move(pointer, at - inset))
              ..onUp = _touch.up,
          ),
        },
        child: Padding(
          padding: EdgeInsets.fromLTRB(inset.dx, inset.dy, inset.dx, _overhangBelow),
          child: LayoutBuilder(
            builder: (context, constraints) {
              _touch.size = constraints.biggest;
              return _wave(context, state, constraints.biggest);
            },
          ),
        ),
      ),
    );
  }

  Widget _wave(BuildContext context, TrimSongState state, Size size) {
    final colors = context.colors;
    final selection = state.selection!;
    final viewport = state.viewport!;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: _KeptSemantics(
            songId: widget.songId,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: TrimWavePainter(
                  bars: state.bars!,
                  selection: selection,
                  viewport: viewport,
                  isKeptDragged: _drag == TrimDrag.kept,
                  colors: colors,
                ),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: TrimMarkersPainter(
              selection: selection,
              viewport: viewport,
              playheadMs: state.playheadMs,
              isPlaying: state.isPreviewing,
              colors: colors,
            ),
          ),
        ),
        for (final edge in TrimEdge.values) _handleSemantics(selection, viewport, edge, size),
        Positioned.fill(
          child: TrimBubbles(
            selection: selection,
            viewport: viewport,
            drag: _drag,
            playingMs: state.isPreviewing ? state.playheadMs : null,
          ),
        ),
      ],
    );
  }

  /// A handle for screen readers: a slider in steps of 0.1 s. One out of view stays reachable at
  /// the side of the waveform, and moving it brings it into view.
  Widget _handleSemantics(
    TrimSelection selection,
    TrimViewport viewport,
    TrimEdge edge,
    Size size,
  ) {
    final l10n = AppLocalizations.of(context);
    final isStart = edge == TrimEdge.start;
    final x = viewport.fractionOf(selection.msOf(edge)).clamp(0.0, 1.0) * size.width;
    final stepMs = selection.stepMs;
    String valueAfter(int deltaMs) {
      final ms = selection.withEdge(edge, (selection.msOf(edge) + deltaMs).toDouble()).msOf(edge);
      final time = formatTrimTime(ms, l10n.localeName);
      return isStart ? l10n.trimSongStartValue(time) : l10n.trimSongEndValue(time);
    }

    return Positioned(
      key: ValueKey('trim-${edge.name}-handle'),
      left: x - (isStart ? TrimWaveTouch.handleOutside : TrimWaveTouch.handleInside),
      top: -TrimWaveTouch.handleOverhang,
      bottom: -TrimWaveTouch.handleOverhang,
      width: TrimWaveTouch.handleOutside + TrimWaveTouch.handleInside,
      child: Semantics(
        container: true,
        slider: true,
        label: isStart ? l10n.trimSongStartHandle : l10n.trimSongEndHandle,
        value: valueAfter(0),
        increasedValue: valueAfter(stepMs),
        decreasedValue: valueAfter(-stepMs),
        onIncrease: () => _viewModel.nudge(edge, stepMs),
        onDecrease: () => _viewModel.nudge(edge, -stepMs),
      ),
    );
  }
}

/// The waveform for screen readers, which can't tap or drag a chosen place on it: a double tap
/// plays from the middle of the part in view, and two actions move the kept part.
class _KeptSemantics extends ConsumerWidget {
  const _KeptSemantics({required this.songId, required this.child});

  final int songId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(trimSongViewModelProvider(songId).notifier);
    final stepMs = ref.watch(tuningProvider).trimSong.bigStepMs;
    final seconds = stepMs / Duration.millisecondsPerSecond;
    void moveKept(int deltaMs) {
      final selection = ref.read(trimSongViewModelProvider(songId)).selection;
      if (selection != null) viewModel.moveKept(selection, deltaMs.toDouble());
    }

    return Semantics(
      container: true,
      button: true,
      label: l10n.trimSongPlayFromView,
      onTap: () {
        final viewport = ref.read(trimSongViewModelProvider(songId)).viewport;
        if (viewport != null) unawaited(viewModel.playFrom(viewport.msAt(0.5)));
      },
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.trimSongKeptEarlier(seconds)): () => moveKept(-stepMs),
        CustomSemanticsAction(label: l10n.trimSongKeptLater(seconds)): () => moveKept(stepMs),
      },
      child: child,
    );
  }
}
