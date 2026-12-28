import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/oklch.dart';
import '../desk_levels.dart';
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

  static const _gap = SizedBox(height: 10);

  final DeskSceneData data;
  final double? levelsHeight;

  @override
  Widget build(BuildContext context) => DeskLevels(
    levels: data.levels,
    isMoving: data.isMoving,
    builder: (context, heights) => _buildScreen(heights),
  );

  Widget _buildScreen(ValueListenable<List<double>?> heights) => DeskSteps(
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
          SizedBox(height: height, child: _buildLevels(share, heights))
        else
          Expanded(child: _buildLevels(share, heights)),
      ],
    ),
  );

  Widget _buildLevels(ValueListenable<double> share, ValueListenable<List<double>?> heights) =>
      RepaintBoundary(
        child: CustomPaint(
          painter: ComputerLevelsPainter(
            share: share,
            heights: heights,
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
          builder: (context, now, _) => FittedBox(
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
    );
  }

  /// Silent for a screen reader: the page's Play and Pause button says what a tap does.
  Widget _buildState(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = _screenInk.withValues(alpha: _stateOpacity);
    return ExcludeSemantics(
      child: Row(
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
      ),
    );
  }
}

/// Twelve bars, as high as the bands of the sound are loud. Where the sound is not measured, and until
/// its first levels are there, they go slowly up and down, each in its own time. Paused they lie low.
class ComputerLevelsPainter extends CustomPainter {
  ComputerLevelsPainter({
    required this.share,
    required this.heights,
    required this.wavesPerPeriod,
    required this.isPlaying,
  }) : super(repaint: Listenable.merge([share, heights]));

  static const int _count = 12;
  static const double _gap = 4;
  static const double _lowest = 0.25;
  static const double _paused = 0.1;
  static const double _lineHeight = 4;
  static const double _linePeriod = 6;

  static final _lines = Paint()
    ..shader = deskStripes(
      cssDegrees: 0,
      width: _lineHeight,
      period: _linePeriod,
      stripe: oklch(0.72, 0.15, 145),
      between: oklch(0.72, 0.15, 145, 0),
      edge: 0.04,
    );

  final ValueListenable<double> share;

  /// The levels of the sound; null while they are not known.
  final ValueListenable<List<double>?> heights;
  final int wavesPerPeriod;
  final bool isPlaying;

  /// The design's spread of heights (30 to 89% of the room) and of head starts (0 to 0.3 waves).
  static double _fullHeightOf(int bar) => (30 + bar * 53 % 60) / 100;
  static double _headStartOf(int bar) => (bar * 37 % 11) / 34;

  /// How much of the room the bar number [bar] fills now.
  double heightOf(int bar) {
    final measured = heights.value;
    if (!isPlaying || measured == null) return _fullHeightOf(bar) * levelOf(bar);
    return math.max(measured[bar], _fullHeightOf(bar) * _paused);
  }

  /// How much of its full height the bar number [bar] has now by its own movement.
  double levelOf(int bar) {
    if (!isPlaying) return _paused;
    final wave = (share.value * wavesPerPeriod + _headStartOf(bar)) % 1;
    final upAndDown = 1 - (2 * wave - 1).abs();
    return _lowest + (1 - _lowest) * Curves.easeInOut.transform(upAndDown);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final width = (size.width - (_count - 1) * _gap) / _count;
    for (var bar = 0; bar < _count; bar++) {
      final highest = heights.value == null ? _fullHeightOf(bar) : 1.0;
      canvas
        ..save()
        ..translate(bar * (width + _gap), size.height)
        ..scale(1, heightOf(bar) / highest)
        ..drawRect(Rect.fromLTRB(0, -size.height * highest, width, 0), _lines)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(ComputerLevelsPainter oldDelegate) =>
      oldDelegate.share != share ||
      oldDelegate.heights != heights ||
      oldDelegate.isPlaying != isPlaying;
}
