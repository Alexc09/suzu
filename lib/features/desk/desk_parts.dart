import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/format/duration_format.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/song_cover.dart';
import 'desk_scene.dart';

/// Artist and time on every scene that names no colour of its own (design tonal-desk.css).
final Color deskTextColor = oklch(0.94, 0.01, 80);

/// A CSS `box-shadow: 0 [y] [blur] black/[opacity]`. CSS blurs with half the length as the sigma;
/// Flutter works its sigma out from the radius in another way.
BoxShadow deskShadow({required double y, required double blur, required double opacity}) =>
    BoxShadow(
      color: Colors.black.withValues(alpha: opacity),
      offset: Offset(0, y),
      blurRadius: (blur / 2 - 0.5) / 0.57735,
    );

/// Light around a shape or a text: a CSS shadow of `0 0 [blur] [color]`.
BoxShadow deskGlow({required double blur, required Color color}) =>
    deskShadow(y: 0, blur: blur, opacity: 1).copyWith(color: color);

/// Letters all of one width, as on a counter or an old screen. iPhones know no "monospace".
const TextStyle deskMonoStyle = TextStyle(
  fontFamily: 'monospace',
  fontFamilyFallback: ['Menlo', AppFonts.body],
  leadingDistribution: TextLeadingDistribution.even,
);

/// A CSS `linear-gradient([cssDegrees], ...)` over [box]; CSS counts clockwise from "upwards".
ui.Gradient deskGradient(Rect box, double cssDegrees, List<Color> colors) {
  final way = _cssDirection(cssDegrees);
  final halfWay = way * ((box.width * way.dx).abs() + (box.height * way.dy).abs()) / 2;
  return ui.Gradient.linear(box.center - halfWay, box.center + halfWay, colors);
}

/// Endless stripes, [width] wide every [period], going on in the direction [cssDegrees].
/// [edge] is how much of the period one colour takes to become the other: very thin stripes
/// need some, or their edges look jagged.
ui.Gradient deskStripes({
  required double cssDegrees,
  required double width,
  required double period,
  required Color stripe,
  required Color between,
  double edge = 0,
}) {
  final share = width / period;
  return ui.Gradient.linear(
    Offset.zero,
    _cssDirection(cssDegrees) * period,
    [stripe, stripe, between, between, stripe],
    [0, share - edge, share, 1 - edge, 1],
    TileMode.repeated,
  );
}

Offset _cssDirection(double cssDegrees) => Offset.fromDirection((cssDegrees - 90) * math.pi / 180);

/// The same shadow as [deskShadow] for a painter.
void paintDeskShadow(
  Canvas canvas,
  RRect shape, {
  required double y,
  required double blur,
  required double opacity,
}) => canvas.drawRRect(
  shape.shift(Offset(0, y)),
  Paint()
    ..color = Colors.black.withValues(alpha: opacity)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
);

/// A CSS `box-shadow: 0 [y] [blur] [color] inset`.
void paintDeskInnerShadow(
  Canvas canvas,
  RRect shape, {
  double y = 0,
  required double blur,
  required Color color,
}) {
  final around = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(shape.outerRect.inflate(2 * blur + y))
    ..addRRect(shape.shift(Offset(0, y)));
  canvas
    ..save()
    ..clipRRect(shape)
    ..drawPath(
      around,
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
    )
    ..restore();
}

/// The light line along the upper edge of a box: the box without the same shape one lower.
void paintDeskLightLine(Canvas canvas, RRect shape, {required double opacity}) => canvas.drawPath(
  Path.combine(
    PathOperation.difference,
    Path()..addRRect(shape),
    Path()..addRRect(shape.shift(const Offset(0, 1))),
  ),
  Paint()..color = Colors.white.withValues(alpha: opacity),
);

/// Wood with a fine grain, lit from above.
@immutable
class DeskWood {
  const DeskWood({
    required this.colors,
    required this.colorDegrees,
    required this.grainDegrees,
    required this.grainWidth,
    required this.grainPeriod,
    required this.grainOpacity,
  });

  static const double _lightLineOpacity = 0.08;

  final List<Color> colors;

  /// Both directions as CSS counts them.
  final double colorDegrees;
  final double grainDegrees;

  final double grainWidth;
  final double grainPeriod;
  final double grainOpacity;

  void paint(Canvas canvas, RRect shape) {
    canvas.drawRRect(shape, Paint()..shader = deskGradient(shape.outerRect, colorDegrees, colors));
    canvas.drawRRect(
      shape,
      Paint()
        ..shader = deskStripes(
          cssDegrees: grainDegrees,
          width: grainWidth,
          period: grainPeriod,
          stripe: Colors.white.withValues(alpha: grainOpacity),
          between: Colors.white.withValues(alpha: 0),
        ),
    );
    paintDeskLightLine(canvas, shape, opacity: _lightLineOpacity);
  }
}

/// The song's cover, [size] square; without one a dark tile with the title's first letter.
class DeskCover extends StatelessWidget {
  const DeskCover({
    super.key,
    required this.data,
    required this.size,
    required this.radius,
    this.letterSize = 64,
  });

  final DeskSceneData data;
  final double size;
  final double radius;
  final double letterSize;

  @override
  Widget build(BuildContext context) {
    final bytes = data.coverBytes;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox.square(
          dimension: size,
          child: bytes == null
              ? _buildLetter()
              : Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stackTrace) => _buildLetter(),
                ),
        ),
      ),
    );
  }

  Widget _buildLetter() => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [oklch(0.42, 0.06, data.hue), oklch(0.26, 0.05, data.hue)],
      ),
    ),
    child: Center(
      child: Text(
        coverInitial(data.title),
        maxLines: 1,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: AppFonts.display,
          fontFamilyFallback: AppFonts.displayFallback,
          fontWeight: FontWeight.w700,
          fontSize: letterSize,
          height: 1,
          leadingDistribution: TextLeadingDistribution.even,
          color: oklch(0.9, 0.03, data.hue),
        ),
      ),
    ),
  );
}

/// Title, artist and what a scene puts [below] them, always as wide as the room.
class DeskWords extends StatelessWidget {
  const DeskWords({
    super.key,
    required this.data,
    required this.titleColor,
    required this.isCentered,
    this.titleStyle,
    this.artistStyle,
    this.artistGap = 6,
    this.below = const [],
  });

  static const double _titleSize = 28;
  static const double _artistSize = 17;
  static const double _artistOpacity = 0.78;

  final DeskSceneData data;
  final Color titleColor;
  final bool isCentered;

  /// What a scene writes in another way than the others do.
  final TextStyle? titleStyle;
  final TextStyle? artistStyle;

  final double artistGap;
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    final align = isCentered ? TextAlign.center : TextAlign.left;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          data.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: TextStyle(
            fontFamily: AppFonts.display,
            fontFamilyFallback: AppFonts.displayFallback,
            fontWeight: FontWeight.w700,
            fontSize: _titleSize,
            height: 1.22,
            leadingDistribution: TextLeadingDistribution.even,
            color: titleColor,
          ).merge(titleStyle),
        ),
        if (data.artist.isNotEmpty) ...[
          SizedBox(height: artistGap),
          Text(
            data.artist,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: align,
            style: TextStyle(
              fontFamily: AppFonts.body,
              fontWeight: FontWeight.w500,
              fontSize: _artistSize,
              height: 1.3,
              leadingDistribution: TextLeadingDistribution.even,
              color: deskTextColor.withValues(alpha: _artistOpacity),
            ).merge(artistStyle),
          ),
        ],
        ...below,
      ],
    );
  }
}

/// "1:59 / 5:08"; only the position while the length is not known. Repaints alone.
class DeskTime extends StatelessWidget {
  const DeskTime({
    super.key,
    required this.progress,
    required this.isCentered,
    this.color,
    this.shadows,
  });

  static const double _size = 14;
  static const double _opacity = 0.62;

  final ValueListenable<DeskProgress> progress;
  final bool isCentered;

  /// Null for the colour most scenes use.
  final Color? color;
  final List<Shadow>? shadows;

  @override
  Widget build(BuildContext context) => SizedBox(
    // A fixed height: a new time then never lays out and paints the words around it.
    height: MediaQuery.textScalerOf(context).scale(_size).ceilToDouble(),
    child: RepaintBoundary(
      child: ValueListenableBuilder(
        valueListenable: progress,
        builder: (context, now, _) => Text(
          _describe(now),
          maxLines: 1,
          textAlign: isCentered ? TextAlign.center : TextAlign.left,
          style: TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w500,
            fontSize: _size,
            height: 1,
            leadingDistribution: TextLeadingDistribution.even,
            fontFeatures: AppFonts.tabularFigures,
            color: color ?? deskTextColor.withValues(alpha: _opacity),
            shadows: shadows,
          ),
        ),
      ),
    ),
  );

  static String _describe(DeskProgress now) {
    final position = formatSongDuration(now.position);
    final isLengthKnown = now.length > Duration.zero;
    return isLengthKnown ? '$position / ${formatSongDuration(now.length)}' : position;
  }
}

/// Lays [child] out [width] wide and shrinks it only when it is too high, as with very large text.
class DeskShrinkToFit extends StatelessWidget {
  const DeskShrinkToFit({
    super.key,
    required this.width,
    required this.alignment,
    required this.child,
  });

  final double width;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: alignment,
    child: SizedBox(width: width, child: child),
  );
}
