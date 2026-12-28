import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/oklch.dart';
import '../desk_levels.dart';
import '../desk_movement.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';

final Color _screenInk = oklch(0.78, 0.15, 145);

/// What the dark screen in the player window of the scene "Computer, 1990s" shows: the running
/// title, the time and the level bars. Without [levelsHeight] the bars fill the room that is left.
class ComputerScreen extends StatelessWidget {
  const ComputerScreen({super.key, required this.data, this.levelsHeight});

  /// Without levels of the sound a bar goes up in 1.7 seconds and down again in as many.
  static const _levelWave = Duration(milliseconds: 3400);

  /// Long, so that the title can go through at nearly the same speed whatever its length is, and
  /// still both title and bars are back where they began when the time starts again.
  static const int _wavesPerPeriod = 50;

  /// One timer for both: a step moves the title by 2 dp, a bar by at most 4.
  static const _stepsPerSecond = 20;

  /// Sideways the lines are closer together, which leaves the bars 64 dp beside the cover.
  SizedBox get _gap => SizedBox(height: levelsHeight == null ? 5 : 10);

  final DeskSceneData data;
  final double? levelsHeight;

  @override
  Widget build(BuildContext context) => DeskLevels(
    levels: data.levels,
    isMoving: data.isMoving,
    isPlaying: data.isPlaying,
    builder: (context, bars) => _buildScreen(bars, isReduced: AppMotion.isReduced(context)),
  );

  Widget _buildScreen(ValueListenable<DeskBars?> bars, {required bool isReduced}) => DeskSteps(
    // The next song's title starts at its beginning.
    key: ValueKey((data.title, data.artist)),
    isMoving: data.isMoving,
    period: _levelWave * _wavesPerPeriod,
    stepsPerSecond: _stepsPerSecond,
    builder: (context, share) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _RunningTitle(data: data, share: share, period: _levelWave * _wavesPerPeriod),
        _gap,
        _TimeAndState(data: data),
        _gap,
        if (levelsHeight case final height?)
          SizedBox(
            height: height,
            child: _buildLevels(share, bars, isReduced: isReduced),
          )
        else
          Expanded(child: _buildLevels(share, bars, isReduced: isReduced)),
      ],
    ),
  );

  Widget _buildLevels(
    ValueListenable<double> share,
    ValueListenable<DeskBars?> bars, {
    required bool isReduced,
  }) => RepaintBoundary(
    child: CustomPaint(
      painter: ComputerLevelsPainter(
        share: share,
        bars: bars,
        isReduced: isReduced,
        wavesPerPeriod: _wavesPerPeriod,
        isPlaying: data.isPlaying,
      ),
    ),
  );
}

/// Title and artist, running to the left without an end. With animations removed they stand still
/// and are cut with "…".
class _RunningTitle extends StatefulWidget {
  const _RunningTitle({required this.data, required this.share, required this.period});

  final DeskSceneData data;
  final ValueListenable<double> share;
  final Duration period;

  @override
  State<_RunningTitle> createState() => _RunningTitleState();
}

class _RunningTitleState extends State<_RunningTitle> {
  /// Between the end of the line and its next beginning.
  static const _separator = '  ·  ';

  static final _style = deskMonoStyle.copyWith(
    fontWeight: FontWeight.w600,
    fontSize: 15,
    height: 1.3,
    color: _screenInk,
  );

  /// Laid out once, not at every step.
  final _line = TextPainter(textDirection: TextDirection.ltr, maxLines: 1);

  String get _words {
    final DeskSceneData(:title, :artist) = widget.data;
    return artist.isEmpty ? title : '$title – $artist';
  }

  void _layOutLine() => _line
    ..text = TextSpan(text: '$_words$_separator', style: _style)
    ..textScaler = MediaQuery.textScalerOf(context)
    ..layout();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _layOutLine();
  }

  @override
  void didUpdateWidget(_RunningTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    _layOutLine();
  }

  @override
  void dispose() {
    _line.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DeskSceneData(:title, :artist) = widget.data;
    return Semantics(
      label: artist.isEmpty ? title : '$title, $artist',
      excludeSemantics: true,
      child: AppMotion.isReduced(context)
          ? Text(_words, maxLines: 1, overflow: TextOverflow.ellipsis, style: _style)
          : RepaintBoundary(
              child: ClipRect(
                child: CustomPaint(
                  size: Size.fromHeight(_line.height),
                  painter: ComputerTitlePainter(
                    line: _line,
                    lineWidth: _line.width,
                    share: widget.share,
                    period: widget.period,
                  ),
                ),
              ),
            ),
    );
  }
}

/// The line again and again, each step a little further to the left.
class ComputerTitlePainter extends CustomPainter {
  ComputerTitlePainter({
    required this.line,
    required this.lineWidth,
    required this.share,
    required this.period,
  }) : super(repaint: share);

  static const double _dpPerSecond = 40;

  final TextPainter line;
  final double lineWidth;
  final ValueListenable<double> share;
  final Duration period;

  /// Whole lines per period, so that the title does not jump when the period starts again.
  int get _linesPerPeriod => math.max(1, (period.inSeconds * _dpPerSecond / lineWidth).round());

  double get offset => share.value * _linesPerPeriod % 1 * lineWidth;

  @override
  void paint(Canvas canvas, Size size) {
    for (var left = -offset; left < size.width; left += lineWidth) {
      line.paint(canvas, Offset(left, 0));
    }
  }

  /// [line] is laid out again in place, so a rebuild always paints.
  @override
  bool shouldRepaint(ComputerTitlePainter oldDelegate) => true;
}

/// The large time and "Playing" or "Paused" beside it.
class _TimeAndState extends StatelessWidget {
  const _TimeAndState({required this.data});

  static const double _timeSize = 30;
  static const double _stateSize = 13;
  static const double _stateOpacity = 0.85;
  static const double _widestState = 140;

  /// The time is large already.
  static const double _largestTimeScale = 1.4;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(child: _buildTime(context)),
      const SizedBox(width: 8),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _widestState),
        child: FittedBox(fit: BoxFit.scaleDown, child: _buildState(context)),
      ),
    ],
  );

  Widget _buildTime(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _largestTimeScale);
    return SizedBox(
      // A fixed height: a new time then never lays out and paints what is around it.
      height: scaler.scale(_timeSize).ceilToDouble(),
      child: RepaintBoundary(
        child: ValueListenableBuilder(
          valueListenable: data.progress,
          // The seek bar tells a screen reader the time.
          builder: (context, now, _) => ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomLeft,
              child: Text(
                formatSongDuration(now.position),
                maxLines: 1,
                textScaler: scaler,
                style: deskMonoStyle.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: _timeSize,
                  height: 1,
                  color: _screenInk,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildState(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = _screenInk.withValues(alpha: _stateOpacity);
    return Row(
      children: [
        Icon(
          data.isPlaying ? AppIcons.playArrow : AppIcons.pause,
          size: MediaQuery.textScalerOf(context).scale(_stateSize),
          color: color,
          fill: 1,
        ),
        const SizedBox(width: 4),
        Text(
          data.isPlaying ? l10n.deskPlaying : l10n.deskPaused,
          maxLines: 1,
          style: deskMonoStyle.copyWith(
            fontWeight: FontWeight.w600,
            fontSize: _stateSize,
            height: 1.3,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// Twelve bars, as high as the bands of the sound are loud, each with a line that stays a moment at
/// its peak. Where the sound is not measured, and until its first levels are there, they go slowly up
/// and down, each in its own time. Paused they sink to a low line; with animations removed they are
/// a flat low row.
class ComputerLevelsPainter extends CustomPainter {
  ComputerLevelsPainter({
    required this.share,
    required this.bars,
    required this.wavesPerPeriod,
    required this.isPlaying,
    required this.isReduced,
  }) : super(repaint: Listenable.merge([share, bars]));

  static const int _count = 12;
  static const double _gap = 5;
  static const double _lowest = 0.25;
  static const double _empty = 0.04;
  static const double _reduced = 0.08;
  static const double _peakLineHeight = 2;
  static const double _segmentHeight = 4;
  static const double _segmentPeriod = 6;

  static final _segments = Paint()
    ..shader = deskStripes(
      cssDegrees: 0,
      width: _segmentHeight,
      period: _segmentPeriod,
      stripe: oklch(0.72, 0.15, 145),
      between: oklch(0.72, 0.15, 145, 0),
      edge: 0.04,
    );
  static final _peakLine = Paint()..color = oklch(0.90, 0.12, 145);

  final ValueListenable<double> share;

  /// Null while the levels of the sound are not known.
  final ValueListenable<DeskBars?> bars;
  final int wavesPerPeriod;
  final bool isPlaying;
  final bool isReduced;

  /// The design's spread of heights (30 to 89% of the room) and of head starts (0 to 0.3 waves).
  static double _fullHeightOf(int bar) => (30 + bar * 53 % 60) / 100;
  static double _headStartOf(int bar) => (bar * 37 % 11) / 34;

  /// How much of the room the bar number [bar] fills now.
  double heightOf(int bar) {
    if (isReduced) return _reduced;
    final measured = bars.value;
    if (measured != null) return math.max(measured.heights[bar], _empty);
    return isPlaying ? _madeUpHeightOf(bar) : _empty;
  }

  double _madeUpHeightOf(int bar) {
    final wave = (share.value * wavesPerPeriod + _headStartOf(bar)) % 1;
    final upAndDown = 1 - (2 * wave - 1).abs();
    return _fullHeightOf(bar) * (_lowest + (1 - _lowest) * Curves.easeInOut.transform(upAndDown));
  }

  /// Where the line of the bar number [bar] is, as a share of the room; null without a line.
  double? peakOf(int bar) {
    final peak = isPlaying && !isReduced ? bars.value?.peaks[bar] : null;
    return peak == null || peak <= _empty ? null : peak;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final width = (size.width - (_count - 1) * _gap) / _count;
    for (var bar = 0; bar < _count; bar++) {
      canvas
        ..save()
        // The segments begin at the bottom.
        ..translate(bar * (width + _gap), size.height)
        ..drawRect(Rect.fromLTRB(0, -size.height * heightOf(bar), width, 0), _segments);
      if (peakOf(bar) case final peak?) {
        final bottom = -math.min(size.height * peak, size.height - _peakLineHeight);
        canvas.drawRect(Rect.fromLTRB(0, bottom - _peakLineHeight, width, bottom), _peakLine);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(ComputerLevelsPainter oldDelegate) =>
      oldDelegate.share != share ||
      oldDelegate.bars != bars ||
      oldDelegate.isPlaying != isPlaying ||
      oldDelegate.isReduced != isReduced;
}
