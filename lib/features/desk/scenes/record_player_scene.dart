import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/oklch.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';

/// A record player seen from above; the cover is the record's label. Measures: tonal-desk.css.
const recordPlayerScene = DeskScene(id: 'record', name: _name, backdrop: _backdrop, build: _build);

String _name(AppLocalizations l10n) => l10n.deskSceneRecord;

Decoration _backdrop(DeskSceneData data) => BoxDecoration(
  gradient: RadialGradient(
    center: const Alignment(0, 2 * _FarthestCornerEllipse.centerY - 1),
    radius: 1,
    colors: [oklch(0.25, 0.03, 55), oklch(0.12, 0.015, 50)],
    stops: const [0, 0.72],
    transform: const _FarthestCornerEllipse(),
  ),
);

/// Turns the circle of a [RadialGradient] with radius 1 into the ellipse that CSS draws from
/// 50% 28% to the farthest corner.
class _FarthestCornerEllipse extends GradientTransform {
  const _FarthestCornerEllipse();

  static const double centerY = 0.28;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final circle = bounds.shortestSide;
    final center = Offset(bounds.center.dx, bounds.top + bounds.height * centerY);
    return Matrix4.identity()
      ..translateByDouble(center.dx, center.dy, 0, 1)
      ..scaleByDouble(
        math.sqrt2 * bounds.width / 2 / circle,
        math.sqrt2 * bounds.height * (1 - centerY) / circle,
        1,
        1,
      )
      ..translateByDouble(-center.dx, -center.dy, 0, 1);
  }
}

Widget _build(BuildContext context, DeskSceneData data) {
  final isUpright = data.isUpright;
  final deckSide = isUpright ? 344.0 : 330.0;
  final words = DeskWords(
    data: data,
    titleColor: oklch(0.92, 0.035, 80),
    isCentered: isUpright,
    below: [
      const SizedBox(height: 14),
      DeskTime(progress: data.progress, isCentered: isUpright),
    ],
  );
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: isUpright ? 34 : 64,
        top: isUpright ? 118 : 41,
        child: _Deck(data: data, side: deckSide),
      ),
      if (isUpright)
        Positioned(
          left: 32,
          right: 32,
          top: 506,
          bottom: 140,
          child: DeskShrinkToFit(width: 348, alignment: Alignment.topCenter, child: words),
        )
      else
        Positioned(
          left: 446,
          right: 52,
          top: 24,
          bottom: 24,
          child: DeskShrinkToFit(width: 417, alignment: Alignment.centerLeft, child: words),
        ),
    ],
  );
}

/// Where the parts lie, as shares of the deck's side.
abstract final class _Shares {
  static const platterLeft = 0.06;
  static const platterTop = 0.09;
  static const platter = 0.76;
  static const disc = 0.712;

  /// Of the disc.
  static const label = 1 - 2 * 0.31;
  static const sheen = platter * (1 - 2 * 0.024);
  static const armWidth = 0.175;
  static const armInset = 0.03;
}

/// The wooden box with the record and the arm. Only the label turns: grooves look the same at every
/// angle, so all else stays painted.
class _Deck extends StatelessWidget {
  const _Deck({required this.data, required this.side});

  static const _turn = Duration(milliseconds: 1800);
  static const _turnStepsPerSecond = 30;

  final DeskSceneData data;
  final double side;

  @override
  Widget build(BuildContext context) {
    final center = Offset(
      (_Shares.platterLeft + _Shares.platter / 2) * side,
      (_Shares.platterTop + _Shares.platter / 2) * side,
    );
    Widget round(double share, Widget child) => Positioned.fromRect(
      rect: Rect.fromCircle(center: center, radius: share * side / 2),
      child: child,
    );

    const labelShare = _Shares.disc * _Shares.label;
    return SizedBox.square(
      dimension: side,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: _DeckPainter(center))),
          ),
          Positioned(right: 0.06 * side, bottom: 0.05 * side, child: const _SpeedSign()),
          round(
            labelShare,
            DeskSteps(
              isMoving: data.isMoving,
              period: _turn,
              stepsPerSecond: _turnStepsPerSecond,
              builder: (context, share) => DeskTurning(
                share: share,
                child: DeskCover(
                  data: data,
                  size: labelShare * side,
                  radius: labelShare * side / 2,
                  letterSize: 34,
                ),
              ),
            ),
          ),
          round(
            _Shares.sheen,
            const RepaintBoundary(child: CustomPaint(painter: _SheenAndPinPainter())),
          ),
          Positioned(
            right: _Shares.armInset * side,
            top: _Shares.armInset * side,
            child: _Arm(data: data, width: _Shares.armWidth * side),
          ),
        ],
      ),
    );
  }
}

/// The round "33" for the turns a minute: part of the picture, not words to read.
class _SpeedSign extends StatelessWidget {
  const _SpeedSign();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: oklch(0.2, 0.02, 50)),
      child: Text(
        '33',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: AppFonts.body,
          fontWeight: FontWeight.w600,
          fontSize: 11,
          height: 1,
          leadingDistribution: TextLeadingDistribution.even,
          color: oklch(0.7, 0.03, 70),
        ),
      ),
    ),
  );
}

/// The arm lies beside the record while paused and goes inwards with the song.
class _Arm extends StatefulWidget {
  const _Arm({required this.data, required this.width});

  final DeskSceneData data;
  final double width;

  @override
  State<_Arm> createState() => _ArmState();
}

class _ArmState extends State<_Arm> with SingleTickerProviderStateMixin {
  /// Shares of a full turn.
  static const double _songStart = 13 / 360;
  static const double _songWay = 17 / 360;
  static const _glideDuration = Duration(milliseconds: 1200);
  static const _glideCurve = Cubic(0.3, 0.7, 0.3, 1);

  /// The page tells the position about once a second; more than this is a jump in the song.
  static const _longestStep = Duration(seconds: 3);

  late final AnimationController _glide;
  late final ValueNotifier<double> _turn;
  late double _glideFrom;
  late double _glideTo;
  late DeskProgress _lastProgress;
  bool _isReduced = false;

  double get _wantedTurn =>
      widget.data.isPlaying ? _songStart + _songWay * widget.data.progress.value.share : 0;

  /// While playing without movement (covered, a small picture) it is simply where it belongs.
  bool get _canGlide => !_isReduced && (widget.data.isMoving || !widget.data.isPlaying);

  @override
  void initState() {
    super.initState();
    _glide = AnimationController(vsync: this, duration: _glideDuration)..addListener(_followGlide);
    _glideFrom = _glideTo = _wantedTurn;
    _turn = ValueNotifier(_wantedTurn);
    _lastProgress = widget.data.progress.value;
    widget.data.progress.addListener(_followSong);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isReduced = AppMotion.isReduced(context);
  }

  @override
  void didUpdateWidget(_Arm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data.progress != widget.data.progress) {
      oldWidget.data.progress.removeListener(_followSong);
      widget.data.progress.addListener(_followSong);
      _followSong();
    }
    if (oldWidget.data.isPlaying != widget.data.isPlaying) _moveTo(_wantedTurn, glides: true);
  }

  void _followSong() {
    final now = widget.data.progress.value;
    final step = now.position - _lastProgress.position;
    final hasJumped = step.isNegative || step > _longestStep || now.length != _lastProgress.length;
    _lastProgress = now;
    _moveTo(_wantedTurn, glides: hasJumped);
  }

  void _moveTo(double turn, {required bool glides}) {
    if (turn == _glideTo) return;
    _glideTo = turn;
    if (glides && _canGlide) {
      _glideFrom = _turn.value;
      _glide.forward(from: 0);
    } else if (!_glide.isAnimating || !_canGlide) {
      _glide.stop();
      _turn.value = turn;
    }
    // Otherwise the glide that runs ends at the new place.
  }

  void _followGlide() {
    final share = _glideCurve.transform(_glide.value);
    _turn.value = _glideFrom + (_glideTo - _glideFrom) * share;
  }

  @override
  void dispose() {
    widget.data.progress.removeListener(_followSong);
    _glide.dispose();
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = widget.width / _ArmPainter.drawing.width;
    return SizedBox.fromSize(
      size: _ArmPainter.drawing * scale,
      child: DeskTurning(
        share: _turn,
        pivot: _ArmPainter.pivot * scale,
        child: const CustomPaint(painter: _ArmPainter()),
      ),
    );
  }
}

/// The arm in the design's own drawing of 60 x 260.
class _ArmPainter extends CustomPainter {
  const _ArmPainter();

  static const drawing = Size(60, 260);
  static const pivot = Offset(30, 30);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / drawing.width);
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.save();
    canvas.translate(0, 5);
    _paintParts(canvas, base: shadow, rod: shadow, head: shadow);
    canvas.restore();
    _paintParts(
      canvas,
      base: Paint()..color = oklch(0.29, 0.006, 250),
      rod: Paint()..color = oklch(0.74, 0.01, 250),
      head: Paint()..color = oklch(0.38, 0.01, 250),
      hub: Paint()..color = oklch(0.58, 0.01, 250),
    );
  }

  void _paintParts(
    Canvas canvas, {
    required Paint base,
    required Paint rod,
    required Paint head,
    Paint? hub,
  }) {
    canvas.drawCircle(pivot, 22, base);
    if (hub != null) canvas.drawCircle(pivot, 9, hub);
    canvas.drawPath(
      Path()
        ..moveTo(pivot.dx, pivot.dy)
        ..lineTo(30, 200)
        ..lineTo(18, 236),
      Paint.from(rod)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.save();
    canvas.translate(17, 243);
    canvas.rotate(18 * math.pi / 180);
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-11, -15, 22, 30), const Radius.circular(4)),
      head,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ArmPainter oldDelegate) => false;
}

/// The wood, the platter and the grooves: all that never moves.
class _DeckPainter extends CustomPainter {
  const _DeckPainter(this.center);

  final Offset center;

  static const _corner = Radius.circular(22);
  static const double _labelRing = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final wood = RRect.fromRectAndRadius(Offset.zero & size, _corner);
    canvas.drawRRect(
      wood.shift(const Offset(0, 24)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 25),
    );
    _paintWood(canvas, wood);
    _paintPlatter(canvas, size.width);
  }

  void _paintWood(Canvas canvas, RRect wood) {
    final box = wood.outerRect;
    canvas.drawRRect(
      wood,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [oklch(0.34, 0.05, 52), oklch(0.23, 0.04, 45)],
        ).createShader(box),
    );
    // Stripes 3 wide every 11, at CSS 100 degrees.
    const cssDegrees = 100 * math.pi / 180;
    const stripes = 11.0;
    const edge = 3 / stripes;
    final light = Colors.white.withValues(alpha: 0.025);
    final clear = Colors.white.withValues(alpha: 0);
    canvas.drawRRect(
      wood,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(math.sin(cssDegrees), -math.cos(cssDegrees)) * stripes,
          [light, light, clear, clear],
          const [0, edge, edge, 1],
          TileMode.repeated,
        ),
    );
    // The light line along the upper edge: the wood without the same shape one lower.
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRRect(wood),
        Path()..addRRect(wood.shift(const Offset(0, 1))),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.08),
    );
  }

  void _paintPlatter(Canvas canvas, double side) {
    final platter = _Shares.platter * side / 2;
    canvas.drawCircle(
      center + const Offset(0, 6),
      platter,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );
    canvas.drawCircle(center, platter, Paint()..color = oklch(0.3, 0.006, 250));

    final disc = _Shares.disc * side / 2;
    canvas.drawCircle(center, disc, Paint()..color = oklch(0.14, 0, 0));
    // Rings of 1.4 dark and 1.4 light; the short ramps between them keep the edges smooth.
    final dark = oklch(0.13, 0, 0);
    final light = oklch(0.18, 0, 0);
    canvas.drawCircle(
      center,
      disc * (1 - 2 * 0.03),
      Paint()
        ..shader = ui.Gradient.radial(
          center,
          2.8,
          [dark, dark, light, light, dark],
          const [0, 0.4, 0.5, 0.9, 1],
          TileMode.repeated,
        ),
    );
    canvas.drawCircle(center, disc * _Shares.label + _labelRing, Paint()..color = oklch(0.1, 0, 0));
  }

  @override
  bool shouldRepaint(_DeckPainter oldDelegate) => oldDelegate.center != center;
}

/// The light on the record, which stays while the record turns, and the pin in its middle.
class _SheenAndPinPainter extends CustomPainter {
  const _SheenAndPinPainter();

  static const double _pinDiameter = 9;

  /// CSS counts from the top, Flutter from the right.
  static const double _fromRadians = (25 - 90) * math.pi / 180;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    Color white(double opacity) => Colors.white.withValues(alpha: opacity);
    canvas.drawCircle(
      center,
      size.width / 2,
      Paint()
        ..shader = SweepGradient(
          colors: [white(0), white(0), white(0.08), white(0), white(0), white(0.06), white(0)],
          stops: const [0, 0.07, 0.11, 0.16, 0.51, 0.61, 0.67],
          transform: const GradientRotation(_fromRadians),
        ).createShader(Offset.zero & size),
    );
    canvas.drawCircle(center, _pinDiameter / 2, Paint()..color = oklch(0.8, 0.01, 250));
  }

  @override
  bool shouldRepaint(_SheenAndPinPainter oldDelegate) => false;
}
