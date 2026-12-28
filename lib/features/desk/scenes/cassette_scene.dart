import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/oklch.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';

/// A cassette in its deck with the song written on its label; the tape winds from the left reel to
/// the right one as the song goes on. Measures: tonal-desk.css.
const cassetteScene = DeskScene(id: 'cassette', name: _name, backdrop: _backdrop, build: _build);

String _name(AppLocalizations l10n) => l10n.deskSceneCassette;

Decoration _backdrop(DeskSceneData data) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [oklch(0.21, 0.008, 250), oklch(0.14, 0.006, 250)],
  ),
);

Widget _build(BuildContext context, DeskSceneData data) => Stack(
  clipBehavior: Clip.none,
  children: data.isUpright
      ? [
          Positioned(left: 96, top: 92, child: _CoverCard(data: data, size: 220)),
          Positioned(
            left: 22,
            top: 352,
            child: _Deck(data: data, places: const _Places(width: 368, tapeHeight: 210)),
          ),
        ]
      : [
          Positioned(left: 56, top: 88, child: _CoverCard(data: data, size: 236)),
          Positioned(
            left: 330,
            top: 50,
            child: _Deck(data: data, places: const _Places(width: 545, tapeHeight: 204)),
          ),
        ],
);

/// The cover as the card of the cassette's box, laid down a little askew.
class _CoverCard extends StatelessWidget {
  const _CoverCard({required this.data, required this.size});

  static const double _radius = 6;
  static const double _angle = -2 * math.pi / 180;

  final DeskSceneData data;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: _angle,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [deskShadow(y: 16, blur: 34, opacity: 0.6)],
      ),
      child: DeskCover(data: data, size: size, radius: _radius),
    ),
  );
}

/// Where the parts lie in a deck of [width]; from the outside in: deck, window, tape, label.
@immutable
class _Places {
  const _Places({required this.width, required this.tapeHeight});

  static const double padding = 20;
  static const double rowHeight = 28;
  static const double _windowPadding = 12;
  static const double _rowGap = 16;
  static const double _reelsSide = 14;
  static const double _reelsBottom = 6;
  static const double _reel = 92;
  static const double _bridgeWidth = 56;

  final double width;
  final double tapeHeight;

  Size get deck => Size(width, rowTop + rowHeight + padding);

  Rect get window => const Offset(padding, padding) & Size(width - 2 * padding, tapeHeight + 24);

  Rect get tape => window.deflate(_windowPadding);

  Rect get label => Rect.fromLTWH(tape.left + 12, tape.top + 10, tape.width - 24, 88);

  Rect get words =>
      Rect.fromLTRB(label.left + 12, label.top + 7, label.right - 34, label.bottom - 7);

  Rect get side => Rect.fromLTWH(label.right - 28, label.top + 8, 20, 20);

  double get rowTop => padding + tapeHeight + 2 * _windowPadding + _rowGap;

  /// Both reels, as high as a full one.
  Rect get reels => Rect.fromLTRB(
    tape.left + _reelsSide,
    tape.bottom - _reelsBottom - _reel,
    tape.right - _reelsSide,
    tape.bottom - _reelsBottom,
  );

  Rect get bridge => Rect.fromCenter(center: reels.center, width: _bridgeWidth, height: 26);

  /// From the end of [reels] to the middle of the reel there: the free width goes in equal parts to
  /// both sides of the two reels and the bridge.
  double get reelInset => (reels.width - 2 * _reel - _bridgeWidth) / 6 + _reel / 2;
}

/// Only the hubs turn, and once a second the tape and the counter change: all else stays painted.
class _Deck extends StatelessWidget {
  const _Deck({required this.data, required this.places});

  static const _turn = Duration(milliseconds: 2600);

  /// A step moves the rim of a hub by 2 dp.
  static const _turnStepsPerSecond = 20;

  static double _shareOf(DeskSceneData data) => data.progress.value.share;

  final DeskSceneData data;
  final _Places places;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: places.deck,
    child: Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(child: CustomPaint(painter: _DeckPainter(places))),
        ),
        Positioned.fromRect(
          rect: places.words,
          child: _LabelWords(data: data, width: places.words.width),
        ),
        Positioned.fromRect(rect: places.side, child: const _SideSign()),
        Positioned.fromRect(
          rect: places.reels,
          child: DeskGlide(
            data: data,
            valueOf: _shareOf,
            builder: (context, share) => RepaintBoundary(
              child: CustomPaint(
                painter: CassetteTapePainter(share: share, reelInset: places.reelInset),
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: places.reels,
          child: DeskSteps(
            isMoving: data.isMoving,
            period: _turn,
            stepsPerSecond: _turnStepsPerSecond,
            builder: (context, share) => RepaintBoundary(
              child: CustomPaint(
                painter: CassetteHubsPainter(turn: share, reelInset: places.reelInset),
              ),
            ),
          ),
        ),
        Positioned(
          left: _Places.padding,
          right: _Places.padding,
          top: places.rowTop,
          height: _Places.rowHeight,
          child: Row(
            children: [
              _Counter(progress: data.progress),
              const SizedBox(width: 16),
              Expanded(child: _Lamp(isPlaying: data.isPlaying)),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Title and artist as if written by hand on the label.
class _LabelWords extends StatelessWidget {
  const _LabelWords({required this.data, required this.width});

  final DeskSceneData data;
  final double width;

  @override
  Widget build(BuildContext context) => DeskShrinkToFit(
    width: width,
    alignment: Alignment.topLeft,
    child: DeskWords(
      data: data,
      isCentered: false,
      titleColor: oklch(0.27, 0.05, 262),
      titleStyle: const TextStyle(
        fontStyle: FontStyle.italic,
        fontWeight: AppFontWeights.semiBoldPlus,
        fontSize: 17,
        height: 1.25,
      ),
      artistGap: 2,
      artistStyle: TextStyle(
        fontFamily: AppFonts.display,
        fontFamilyFallback: AppFonts.displayFallback,
        fontStyle: FontStyle.italic,
        fontSize: 14,
        color: oklch(0.38, 0.04, 262),
      ),
    ),
  );
}

/// The round "A" of the cassette's first side: part of the picture, not words to read.
class _SideSign extends StatelessWidget {
  const _SideSign();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: oklch(0.32, 0.05, 262)),
      child: Center(
        child: Text(
          'A',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
            fontSize: 11,
            height: 1,
            leadingDistribution: TextLeadingDistribution.even,
            color: oklch(0.85, 0.03, 85),
          ),
        ),
      ),
    ),
  );
}

/// The four wheels with minutes and seconds. Repaints alone; every wheel has a fixed size.
class _Counter extends StatelessWidget {
  const _Counter({required this.progress});

  static const double _wheelGap = 2;
  static const double _minutesGap = 9;

  final ValueListenable<DeskProgress> progress;

  /// "0159". It has two wheels for the minutes and starts again after 99, as a real one does.
  static String _digitsAt(Duration position) {
    String two(int number) => number.toString().padLeft(2, '0');
    return two(position.inMinutes % 100) + two(position.inSeconds % 60);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: ValueListenableBuilder(
        valueListenable: progress,
        builder: (context, now, _) {
          final digits = _digitsAt(now.position);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Wheel(digits[0]),
              const SizedBox(width: _wheelGap),
              _Wheel(digits[1]),
              const SizedBox(width: _minutesGap),
              _Wheel(digits[2]),
              const SizedBox(width: _wheelGap),
              _Wheel(digits[3]),
            ],
          );
        },
      ),
    ),
  );
}

class _Wheel extends StatelessWidget {
  const _Wheel(this.digit);

  /// Larger digits would not fit on the wheel.
  static const double _largestTextScale = 1.5;

  final String digit;

  @override
  Widget build(BuildContext context) => Container(
    width: 19,
    height: _Places.rowHeight,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: oklch(0.11, 0, 0),
      borderRadius: const BorderRadius.all(Radius.circular(3)),
    ),
    child: Text(
      digit,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _largestTextScale),
      style: TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: const ['Menlo', AppFonts.body], // iPhones know no "monospace".
        fontWeight: FontWeight.w600,
        fontSize: 16,
        height: 1,
        leadingDistribution: TextLeadingDistribution.even,
        color: oklch(0.84, 0.02, 80),
      ),
    ),
  );
}

/// Green "PLAY" or amber "PAUSE". Silent for a screen reader: the page's Play and Pause button says
/// what a tap does, and this would say the opposite.
class _Lamp extends StatelessWidget {
  const _Lamp({required this.isPlaying});

  static const double _textSize = 12;

  final bool isPlaying;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final light = isPlaying ? oklch(0.72, 0.14, 150) : oklch(0.75, 0.13, 75);
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: light,
                boxShadow: [
                  deskShadow(
                    y: 0,
                    blur: 8,
                    opacity: 1,
                  ).copyWith(color: light.withValues(alpha: 0.7)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              (isPlaying ? l10n.play : l10n.pause).toUpperCase(),
              maxLines: 1,
              style: TextStyle(
                fontFamily: AppFonts.body,
                fontWeight: AppFontWeights.semiBoldPlus,
                fontSize: _textSize,
                height: 1,
                leadingDistribution: TextLeadingDistribution.even,
                letterSpacing: 0.12 * _textSize,
                color: oklch(0.7, 0.01, 250),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The deck, the window, the cassette and its empty label: all that never moves.
class _DeckPainter extends CustomPainter {
  const _DeckPainter(this.places);

  static const double _ruleEvery = 22;

  final _Places places;

  @override
  void paint(Canvas canvas, Size size) {
    final deck = _rounded(Offset.zero & size, 22);
    paintDeskShadow(canvas, deck, y: 20, blur: 44, opacity: 0.55);
    _fill(canvas, deck, oklch(0.27, 0.005, 250), oklch(0.2, 0.005, 250));
    paintDeskLightLine(canvas, deck, opacity: 0.07);

    final window = _rounded(places.window, 12);
    canvas.drawRRect(window, Paint()..color = oklch(0.09, 0, 0));
    paintDeskInnerShadow(canvas, window, y: 2, blur: 8, color: Colors.black.withValues(alpha: 0.7));
    _fill(canvas, _rounded(places.tape, 10), oklch(0.32, 0.008, 250), oklch(0.25, 0.008, 250));
    canvas.drawRRect(_rounded(places.bridge, 6), Paint()..color = oklch(0.13, 0, 0, 0.7));
    _paintLabel(canvas);
  }

  void _fill(Canvas canvas, RRect shape, Color top, Color bottom) =>
      canvas.drawRRect(shape, Paint()..shader = deskGradient(shape.outerRect, 180, [top, bottom]));

  void _paintLabel(Canvas canvas) {
    final label = places.label;
    final shape = _rounded(label, 6);
    canvas
      ..save()
      ..clipRRect(shape)
      ..drawRect(label, Paint()..color = oklch(0.74, 0.03, 85));
    final rule = Paint()..color = oklch(0.6, 0.04, 250, 0.35);
    for (var bottom = _ruleEvery; bottom <= label.height; bottom += _ruleEvery) {
      canvas.drawRect(Rect.fromLTWH(label.left, label.top + bottom - 1, label.width, 1), rule);
    }
    canvas.restore();
  }

  static RRect _rounded(Rect rect, double radius) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  bool shouldRepaint(_DeckPainter oldDelegate) => oldDelegate.places != places;
}

/// The tape on both reels: what the left one loses the right one gets.
class CassetteTapePainter extends CustomPainter {
  CassetteTapePainter({required this.share, required this.reelInset}) : super(repaint: share);

  static const double _empty = 38;
  static const double _full = 90;

  /// CSS sizes the gradient to the corner of the reel's square.
  static const double _gradientReach = math.sqrt2;

  final ValueListenable<double> share;
  final double reelInset;

  double get leftDiameter => _full - (_full - _empty) * share.value;
  double get rightDiameter => _empty + (_full - _empty) * share.value;

  @override
  void paint(Canvas canvas, Size size) {
    _paintReel(canvas, Offset(reelInset, size.height / 2), leftDiameter / 2);
    _paintReel(canvas, Offset(size.width - reelInset, size.height / 2), rightDiameter / 2);
  }

  void _paintReel(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(center, radius + 1, Paint()..color = Colors.black.withValues(alpha: 0.5));
    final inner = oklch(0.26, 0.03, 45);
    final outer = oklch(0.2, 0.025, 40);
    final reach = Rect.fromCircle(center: center, radius: radius * _gradientReach);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [inner, inner, outer, outer],
          stops: const [0, 0.55, 0.56, 1],
        ).createShader(reach),
    );
  }

  @override
  bool shouldRepaint(CassetteTapePainter oldDelegate) =>
      oldDelegate.share != share || oldDelegate.reelInset != reelInset;
}

/// The two toothed hubs, which turn together.
class CassetteHubsPainter extends CustomPainter {
  CassetteHubsPainter({required this.turn, required this.reelInset}) : super(repaint: turn);

  static const double _hole = 7.25;
  static const double _radius = 18;
  static const int _teeth = 6;
  static const double _toothAngle = 18 * math.pi / 180;

  final ValueListenable<double> turn;
  final double reelInset;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _radius - _hole;
    for (final x in [reelInset, size.width - reelInset]) {
      final middle = Rect.fromCircle(
        center: Offset(x, size.height / 2),
        radius: (_radius + _hole) / 2,
      );
      canvas.drawOval(middle, ring..color = oklch(0.3, 0, 0));
      ring.color = oklch(0.84, 0.005, 250);
      for (var tooth = 0; tooth < _teeth; tooth++) {
        final start = (turn.value + tooth / _teeth) * 2 * math.pi - math.pi / 2;
        canvas.drawArc(middle, start, _toothAngle, false, ring);
      }
    }
  }

  @override
  bool shouldRepaint(CassetteHubsPainter oldDelegate) =>
      oldDelegate.turn != turn || oldDelegate.reelInset != reelInset;
}
