import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/oklch.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';

/// An old wooden radio: the needle on its glowing dial shows how far the song is, and nothing else
/// moves. Measures: tonal-desk.css.
const radioScene = DeskScene(id: 'radio', name: _name, backdrop: _backdrop, build: _build);

String _name(AppLocalizations l10n) => l10n.deskSceneRadio;

Decoration _backdrop(DeskSceneData data) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [oklch(0.21, 0.025, 60), oklch(0.13, 0.018, 50)],
  ),
);

Widget _build(BuildContext context, DeskSceneData data) => Stack(
  clipBehavior: Clip.none,
  children: [
    if (data.isUpright)
      Positioned(
        left: 30,
        right: 30,
        top: 104,
        bottom: 140,
        child: _Cabinet(topRadius: 172, bottomRadius: 26, child: _UprightFront(data: data)),
      )
    else
      Positioned(
        left: 40,
        right: 40,
        top: 32,
        bottom: 32,
        child: _Cabinet(topRadius: 30, bottomRadius: 30, child: _SidewaysFront(data: data)),
      ),
  ],
);

const double _dialHeight = 88;

/// The wooden box around the front.
class _Cabinet extends StatelessWidget {
  const _Cabinet({required this.topRadius, required this.bottomRadius, required this.child});

  final double topRadius;
  final double bottomRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _CabinetPainter(topRadius: topRadius, bottomRadius: bottomRadius),
          ),
        ),
      ),
      Positioned.fill(
        child: Padding(padding: const EdgeInsets.all(24), child: child),
      ),
    ],
  );
}

class _UprightFront extends StatelessWidget {
  const _UprightFront({required this.data});

  /// Very large words shrink from here on, so that the cover keeps its place in the cloth.
  static const double _highestWords = 190;
  static const double _wordsWidth = 288;
  static const _gap = SizedBox(height: 18);

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: _Speaker(data: data, topRadius: 148, bottomRadius: 14)),
      _gap,
      SizedBox(
        height: _dialHeight,
        child: _Dial(data: data),
      ),
      _gap,
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: _highestWords),
        child: DeskShrinkToFit(
          width: _wordsWidth,
          alignment: Alignment.center,
          child: _Words(data: data),
        ),
      ),
      _gap,
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 28),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [_Knob(), _Knob()]),
      ),
    ],
  );
}

class _SidewaysFront extends StatelessWidget {
  const _SidewaysFront({required this.data});

  static const double _speakerWidth = 300;
  static const double _wordsWidth = 463;
  static const double _gap = 24;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        width: _speakerWidth,
        child: _Speaker(data: data, topRadius: 18, bottomRadius: 18),
      ),
      const SizedBox(width: _gap),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: _dialHeight,
              child: _Dial(data: data),
            ),
            const SizedBox(height: _gap),
            Expanded(
              child: DeskShrinkToFit(
                width: _wordsWidth,
                alignment: Alignment.centerLeft,
                child: _Words(data: data),
              ),
            ),
            const SizedBox(height: _gap),
            const Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [_Knob(), SizedBox(width: 18), _Knob()],
            ),
          ],
        ),
      ),
    ],
  );
}

class _Words extends StatelessWidget {
  const _Words({required this.data});

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => DeskWords(
    data: data,
    isCentered: data.isUpright,
    titleColor: oklch(0.92, 0.035, 80),
    titleStyle: const TextStyle(fontSize: 25),
  );
}

/// The cloth of the loudspeaker with the cover as a round badge on it.
class _Speaker extends StatelessWidget {
  const _Speaker({required this.data, required this.topRadius, required this.bottomRadius});

  final DeskSceneData data;
  final double topRadius;
  final double bottomRadius;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _SpeakerPainter(topRadius: topRadius, bottomRadius: bottomRadius),
      child: Center(
        child: DeskCover(
          data: data,
          size: _SpeakerPainter.badge,
          radius: _SpeakerPainter.badge / 2,
        ),
      ),
    ),
  );
}

/// The dial glows while the song plays and is darker while it is paused.
class _Dial extends StatelessWidget {
  const _Dial({required this.data});

  static double _lightOf(DeskSceneData data) => data.isPlaying ? 1 : 0;
  static double _shareOf(DeskSceneData data) => data.progress.value.share;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => DeskGlide(
    data: data,
    valueOf: _lightOf,
    duration: const Duration(milliseconds: 1200),
    curve: Curves.ease,
    builder: (context, light) => Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: _ScalePainter(light: light)),
        ),
        DeskGlide(
          data: data,
          valueOf: _shareOf,
          builder: (context, share) => RepaintBoundary(
            child: CustomPaint(
              painter: RadioNeedlePainter(share: share, light: light),
            ),
          ),
        ),
      ],
    ),
  );
}

/// From the dial's ends to the first and the last mark.
const double _scaleInset = 18;

/// [color] on the dial at [light] from 0 (paused) to 1: CSS `brightness(.55) saturate(.6)`. On
/// each colour instead of a ColorFiltered, which would cost a layer in every frame.
Color _lit(Color color, double light) {
  final brightness = 0.55 + 0.45 * light;
  final saturation = 0.6 + 0.4 * light;
  final red = color.r * brightness;
  final green = color.g * brightness;
  final blue = color.b * brightness;
  final grey = 0.213 * red + 0.715 * green + 0.072 * blue;
  double channel(double value) => (grey + (value - grey) * saturation).clamp(0, 1);
  return Color.from(alpha: color.a, red: channel(red), green: channel(green), blue: channel(blue));
}

/// The glass of the dial with its marks and numbers.
class _ScalePainter extends CustomPainter {
  _ScalePainter({required this.light}) : super(repaint: light);

  static const _corner = Radius.circular(12);
  static const double _marksTop = 12;
  static const double _numbersTop = 36;
  static const int _steps = 20;

  /// Every fourth mark is a big one with a number.
  static const _numbers = ['54', '70', '90', '110', '130', '160'];
  static const int _stepsPerNumber = 4;

  final ValueListenable<double> light;

  @override
  void paint(Canvas canvas, Size size) {
    final glass = RRect.fromRectAndRadius(Offset.zero & size, _corner);
    canvas.drawRRect(
      glass,
      Paint()
        ..color = _lit(oklch(0.6, 0.12, 70, 0.3), light.value)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    canvas.drawRRect(
      glass,
      Paint()
        ..shader = deskGradient(glass.outerRect, 180, [
          _lit(oklch(0.5, 0.105, 72), light.value),
          _lit(oklch(0.41, 0.095, 62), light.value),
        ]),
    );
    paintDeskInnerShadow(canvas, glass, blur: 18, color: _lit(oklch(0.28, 0.07, 50), light.value));
    _paintMarks(canvas, size.width - 2 * _scaleInset);
  }

  void _paintMarks(Canvas canvas, double scaleWidth) {
    final ink = Paint()..color = _lit(oklch(0.24, 0.04, 50), light.value);
    for (var step = 0; step <= _steps; step++) {
      final left = _scaleInset + scaleWidth * step / _steps;
      final isBig = step % _stepsPerNumber == 0;
      final mark = isBig ? const Size(2, 16) : const Size(1.5, 10);
      canvas.drawRect(Offset(left, _marksTop) & mark, ink);
      if (isBig) _paintNumber(canvas, _numbers[step ~/ _stepsPerNumber], left);
    }
  }

  /// Part of the picture: it doesn't grow with large text and is not read aloud.
  void _paintNumber(Canvas canvas, String number, double middle) {
    final text = TextPainter(
      text: TextSpan(
        text: number,
        style: TextStyle(
          fontFamily: AppFonts.body,
          fontWeight: AppFontWeights.semiBoldPlus,
          fontSize: 12,
          height: 1,
          leadingDistribution: TextLeadingDistribution.even,
          color: _lit(oklch(0.25, 0.05, 50), light.value),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, Offset(middle - text.width / 2, _numbersTop));
    text.dispose();
  }

  @override
  bool shouldRepaint(_ScalePainter oldDelegate) => oldDelegate.light != light;
}

/// The red needle at the song's place on the scale.
class RadioNeedlePainter extends CustomPainter {
  RadioNeedlePainter({required this.share, required this.light})
    : super(repaint: Listenable.merge([share, light]));

  static const double _width = 3;
  static const double _inset = 6;

  final ValueListenable<double> share;
  final ValueListenable<double> light;

  @override
  void paint(Canvas canvas, Size size) {
    final left = _scaleInset + (size.width - 2 * _scaleInset) * share.value;
    final needle = RRect.fromRectAndRadius(
      Rect.fromLTRB(left, _inset, left + _width, size.height - _inset),
      const Radius.circular(_width / 2),
    );
    canvas.drawRRect(
      needle,
      Paint()
        ..color = _lit(oklch(0.47, 0.16, 32, 0.6), light.value)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(needle, Paint()..color = _lit(oklch(0.47, 0.16, 32), light.value));
  }

  @override
  bool shouldRepaint(RadioNeedlePainter oldDelegate) =>
      oldDelegate.share != share || oldDelegate.light != light;
}

class _Knob extends StatelessWidget {
  const _Knob();

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size.square(48), painter: _KnobPainter());
}

/// A knob with the light from the upper left. It is only a picture: nothing happens on a tap.
class _KnobPainter extends CustomPainter {
  const _KnobPainter();

  /// Where the light falls, as shares of the size; CSS goes on to the farthest corner.
  static const double _lightX = 0.4;
  static const double _lightY = 0.35;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final circle = RRect.fromRectAndRadius(box, Radius.circular(size.width / 2));
    paintDeskShadow(canvas, circle, y: 4, blur: 10, opacity: 0.6);
    final light = Offset(size.width * _lightX, size.height * _lightY);
    final reach = math.sqrt(math.pow(1 - _lightX, 2) + math.pow(1 - _lightY, 2)) * size.width;
    canvas.drawRRect(
      circle,
      Paint()
        ..shader = RadialGradient(
          colors: [oklch(0.36, 0.02, 60), oklch(0.17, 0.01, 50)],
        ).createShader(Rect.fromCircle(center: light, radius: reach)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width / 2 - 1.5, 6, 3, 12),
        const Radius.circular(1.5),
      ),
      Paint()..color = oklch(0.72, 0.04, 75),
    );
  }

  @override
  bool shouldRepaint(_KnobPainter oldDelegate) => false;
}

RRect _archedBox(Rect box, double topRadius, double bottomRadius) => RRect.fromRectAndCorners(
  box,
  topLeft: Radius.circular(topRadius),
  topRight: Radius.circular(topRadius),
  bottomLeft: Radius.circular(bottomRadius),
  bottomRight: Radius.circular(bottomRadius),
);

class _CabinetPainter extends CustomPainter {
  const _CabinetPainter({required this.topRadius, required this.bottomRadius});

  static final _wood = DeskWood(
    colors: [oklch(0.39, 0.07, 45), oklch(0.26, 0.05, 40)],
    colorDegrees: 160,
    grainDegrees: 95,
    grainWidth: 4,
    grainPeriod: 13,
    grainOpacity: 0.022,
  );

  final double topRadius;
  final double bottomRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = _archedBox(Offset.zero & size, topRadius, bottomRadius);
    paintDeskShadow(canvas, box, y: 26, blur: 60, opacity: 0.6);
    _wood.paint(canvas, box);
  }

  @override
  bool shouldRepaint(_CabinetPainter oldDelegate) =>
      oldDelegate.topRadius != topRadius || oldDelegate.bottomRadius != bottomRadius;
}

/// The woven cloth in its frame, and the brass ring around the cover.
class _SpeakerPainter extends CustomPainter {
  const _SpeakerPainter({required this.topRadius, required this.bottomRadius});

  static const double badge = 150;
  static const double _ring = 6;
  static const double _frame = 6;

  final double topRadius;
  final double bottomRadius;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = _archedBox(Offset.zero & size, topRadius, bottomRadius);
    canvas.drawRRect(frame, Paint()..color = oklch(0.31, 0.05, 45));
    canvas.drawRRect(
      frame.deflate(_frame),
      Paint()
        ..shader = deskStripes(
          cssDegrees: 45,
          width: 2,
          period: 4,
          stripe: oklch(0.29, 0.03, 70),
          between: oklch(0.23, 0.03, 65),
          edge: 0.1,
        ),
    );
    final cover = Rect.fromCircle(center: size.center(Offset.zero), radius: badge / 2);
    paintDeskShadow(
      canvas,
      RRect.fromRectAndRadius(cover, const Radius.circular(badge / 2)),
      y: 8,
      blur: 24,
      opacity: 0.6,
    );
    canvas.drawCircle(cover.center, badge / 2 + _ring, Paint()..color = oklch(0.5, 0.06, 75));
  }

  @override
  bool shouldRepaint(_SpeakerPainter oldDelegate) =>
      oldDelegate.topRadius != topRadius || oldDelegate.bottomRadius != bottomRadius;
}
