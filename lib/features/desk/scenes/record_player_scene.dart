import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/oklch.dart';
import '../desk_metal_key.dart';
import '../desk_movement.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';
import '../desk_touch.dart';
import '../desk_track.dart';

/// A record player seen from above; the cover is the record's label. Measures: tonal-desk.css.
const recordPlayerScene = DeskScene(
  id: 'record',
  name: _name,
  backdrop: _backdrop,
  build: _build,
  hasOwnControls: true,
);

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
  final words = DeskWords(
    data: data,
    titleColor: oklch(0.92, 0.035, 80),
    isCentered: isUpright,
    below: [
      const SizedBox(height: 14),
      // The arm tells the screen reader the place in the song.
      ExcludeSemantics(
        child: DeskTime(progress: data.progress, isCentered: isUpright),
      ),
    ],
  );
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned(
        left: isUpright ? 34 : 64,
        top: isUpright ? 118 : 30,
        child: _Deck(data: data, places: isUpright ? _Places.upright : _Places.sideways),
      ),
      if (isUpright)
        Positioned(
          left: 32,
          right: 32,
          top: 556,
          bottom: 24,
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

/// Where the parts lie on the deck.
@immutable
class _Places {
  const _Places({
    required this.deck,
    required this.skipKey,
    required this.keyGap,
    required this.keysBottom,
  });

  static const upright = _Places(
    deck: Size(344, 404),
    skipKey: Size(64, 56),
    keyGap: 10,
    keysBottom: 18,
  );
  static const sideways = _Places(
    deck: Size(300, 352),
    skipKey: Size(56, 52),
    keyGap: 8,
    keysBottom: 14,
  );

  final Size deck;

  /// Previous and Next; Start · Stop has the room between them.
  final Size skipKey;
  final double keyGap;
  final double keysBottom;

  static const double _side = 0.06;

  Offset get platterCenter => Offset(
    (_side + _Shares.platter / 2) * deck.width,
    0.08 * deck.height + _Shares.platter / 2 * deck.width,
  );

  /// Beside the record, as it lies while paused.
  Rect get arm {
    final width = 0.175 * deck.width;
    return Rect.fromLTWH(
      deck.width * (1 - 0.03) - width,
      0.03 * deck.height,
      width,
      width / _ArmPainter.drawing.aspectRatio,
    );
  }

  Rect get keys => Rect.fromLTWH(
    _side * deck.width,
    deck.height - keysBottom - skipKey.height,
    (1 - 2 * _side) * deck.width,
    skipKey.height,
  );

  Rect get previousKey => keys.topLeft & skipKey;
  Rect get nextKey => Offset(keys.right - skipKey.width, keys.top) & skipKey;
  Rect get startKey =>
      Rect.fromLTRB(previousKey.right + keyGap, keys.top, nextKey.left - keyGap, keys.bottom);
}

/// Shares of the deck's width.
abstract final class _Shares {
  static const platter = 0.76;
  static const disc = 0.712;

  /// Of the disc.
  static const label = 1 - 2 * 0.31;
  static const sheen = platter * (1 - 2 * 0.024);
}

/// The wooden box with the record and the arm. Only the label turns: grooves look the same at every
/// angle, so all else stays painted.
class _Deck extends StatelessWidget {
  const _Deck({required this.data, required this.places});

  static const _turn = Duration(milliseconds: 1800);
  static const _turnStepsPerSecond = 30;

  final DeskSceneData data;
  final _Places places;

  @override
  Widget build(BuildContext context) {
    final center = places.platterCenter;
    final side = places.deck.width;
    Widget round(double share, Widget child) => Positioned.fromRect(
      rect: Rect.fromCircle(center: center, radius: share * side / 2),
      child: child,
    );

    const labelShare = _Shares.disc * _Shares.label;
    return SizedBox.fromSize(
      size: places.deck,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: _DeckPainter(center))),
          ),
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
          round(
            _Shares.platter,
            // Only for the touches: the corners beside the round platter are not the record.
            ClipOval(
              clipBehavior: Clip.none,
              child: DeskKey(
                label: null,
                onPressed: data.actions.playPause,
                builder: (_, _) => const SizedBox.expand(),
              ),
            ),
          ),
          ..._buildKeys(AppLocalizations.of(context)),
          Positioned.fill(
            right: -_ArmState.reach,
            child: _Arm(data: data, place: places.arm),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildKeys(AppLocalizations l10n) {
    Widget key(Rect place, String label, VoidCallback onPressed, Widget picture) =>
        Positioned.fromRect(
          rect: place,
          child: DeskKey(
            label: label,
            onPressed: onPressed,
            builder: (_, isPressed) => RepaintBoundary(
              child: DeskMetalKey(look: _keyLook, isDown: isPressed, child: picture),
            ),
          ),
        );
    Widget icon(IconData icon) => Icon(icon, size: 26, fill: 1, color: _keyColor);
    final actions = data.actions;
    return [
      key(places.previousKey, l10n.previous, actions.previous, icon(AppIcons.fastRewind)),
      key(
        places.startKey,
        data.isPlaying ? l10n.pause : l10n.play,
        actions.playPause,
        _StartStop(isPlaying: data.isPlaying),
      ),
      key(places.nextKey, l10n.next, actions.next, icon(AppIcons.fastForward)),
    ];
  }
}

final _keyColor = oklch(0.84, 0.02, 80);

/// Brushed dark metal.
final _keyLook = DeskMetalLook(
  up: (oklch(0.33, 0.008, 250), oklch(0.24, 0.008, 250)),
  down: (oklch(0.22, 0.008, 250), oklch(0.27, 0.008, 250)),
  topRadius: 10,
  bottomRadius: 10,
  lightLine: 0.14,
  edge: oklch(0.13, 0.01, 50),
  edgeHeight: 3,
  shadow: (y: 6, blur: 12, opacity: 0.45),
  innerShadow: (y: 2, blur: 6, opacity: 0.55),
  travel: 2,
);

/// The words on the middle key, with a green lamp that is lit while the record turns.
class _StartStop extends StatelessWidget {
  const _StartStop({required this.isPlaying});

  static const double _textSize = 12;
  static const double _lampSize = 8;

  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final light = isPlaying ? oklch(0.72, 0.14, 150) : oklch(0.35, 0.02, 150);
    return Padding(
      padding: const EdgeInsets.all(8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: _lampSize,
              height: _lampSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: light,
                boxShadow: [if (isPlaying) deskGlow(blur: 8, color: light.withValues(alpha: 0.7))],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              AppLocalizations.of(context).deskStartStop.toUpperCase(),
              maxLines: 1,
              style: TextStyle(
                fontFamily: AppFonts.body,
                fontWeight: AppFontWeights.semiBoldPlus,
                fontSize: _textSize,
                height: 1,
                leadingDistribution: TextLeadingDistribution.even,
                letterSpacing: 0.12 * _textSize,
                color: _keyColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The arm lies beside the record while paused and goes inwards with the song. A finger moves it over
/// the record; held, it lies there also while paused. As large as the deck and its [_ArmState.reach], so
/// that it takes touches wherever it is.
class _Arm extends StatefulWidget {
  const _Arm({required this.data, required this.place});

  final DeskSceneData data;

  /// On the deck, while the arm lies beside the record.
  final Rect place;

  @override
  State<_Arm> createState() => _ArmState();
}

class _ArmState extends State<_Arm> {
  /// Shares of a full turn.
  static const double _songStart = 13 / 360;
  static const double _songWay = 17 / 360;

  /// So far beside the arm it can still be grabbed.
  static const double reach = 20;

  bool _isTouched = false;

  static double _turnOf(DeskSceneData data) {
    final now = data.progress.value;
    return data.isPlaying || now.isHeld ? _songStart + _songWay * now.share : 0;
  }

  @override
  Widget build(BuildContext context) {
    final _Arm(:data, :place) = widget;
    final pivot = _ArmPainter.pivot * (place.width / _ArmPainter.drawing.width);
    return DeskGlide(
      data: data,
      valueOf: _turnOf,
      duration: const Duration(milliseconds: 1200),
      curve: const Cubic(0.3, 0.7, 0.3, 1),
      glidesWhenLetGo: true,
      builder: (context, turn) => DeskTurning(
        share: turn,
        pivot: place.topLeft + pivot,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: place.left - reach,
              top: place.top,
              width: place.width + 2 * reach,
              height: place.height,
              child: DeskDragArea(
                data: data,
                isSpoken: true,
                isGrabbed: true,
                onTap: data.actions.playPause,
                onTouched: (isTouched) => setState(() => _isTouched = isTouched),
                // The area turns with the arm: only the angle between the two ends counts.
                track: DeskArcTrack(
                  pivot: pivot + const Offset(reach, 0),
                  startAngle: math.pi / 2,
                  endAngle: math.pi / 2 + _songWay * 2 * math.pi,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: reach),
                  child: CustomPaint(painter: _ArmPainter(isHeld: _isTouched)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The arm in the design's own drawing of 60 x 260.
class _ArmPainter extends CustomPainter {
  const _ArmPainter({required this.isHeld});

  static const drawing = Size(60, 260);
  static const pivot = Offset(30, 30);

  /// It is lifted then: the shadow falls farther, and the head is lighter.
  final bool isHeld;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / drawing.width);
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: isHeld ? 0.6 : 0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, isHeld ? 5 : 3);
    canvas.save();
    canvas.translate(0, isHeld ? 12 : 5);
    _paintParts(canvas, base: shadow, rod: shadow, head: shadow);
    canvas.restore();
    _paintParts(
      canvas,
      base: Paint()..color = oklch(0.29, 0.006, 250),
      rod: Paint()..color = oklch(0.74, 0.01, 250),
      head: Paint()..color = oklch(isHeld ? 0.55 : 0.38, 0.01, 250),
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
  bool shouldRepaint(_ArmPainter oldDelegate) => oldDelegate.isHeld != isHeld;
}

/// The wood, the platter and the grooves: all that never moves.
class _DeckPainter extends CustomPainter {
  const _DeckPainter(this.center);

  final Offset center;

  static const _corner = Radius.circular(22);
  static const double _labelRing = 3;

  static final _wood = DeskWood(
    colors: [oklch(0.34, 0.05, 52), oklch(0.23, 0.04, 45)],
    colorDegrees: 135,
    grainDegrees: 100,
    grainWidth: 3,
    grainPeriod: 11,
    grainOpacity: 0.025,
  );

  @override
  void paint(Canvas canvas, Size size) {
    final wood = RRect.fromRectAndRadius(Offset.zero & size, _corner);
    paintDeskShadow(canvas, wood, y: 24, blur: 50, opacity: 0.6);
    _wood.paint(canvas, wood);
    _paintPlatter(canvas, size.width);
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
