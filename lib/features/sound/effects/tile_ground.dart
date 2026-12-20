import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import 'tile_room.dart';

/// The ground of every tile in "EQ & FX": see-through, with the part that is set in `primary`.
class TileGround extends StatelessWidget {
  const TileGround({
    super.key,
    required this.filled,
    required this.middle,
    required this.isHeld,
    required this.builder,
  });

  /// Shares of the width, from the start side.
  final Rect filled;

  /// Where a tile that fills from its middle has its two marks; null for the others.
  final double? middle;

  /// Under a finger the fill follows at once.
  final bool isHeld;

  /// The words, for what is filled now (shares from the left).
  final Widget Function(Rect filled) builder;

  static const double minHeight = 76;
  static const double radius = 20;
  static const double _emptyOpacity = 0.07;

  static Color emptyColor(BuildContext context) =>
      context.colors.onSurface.withValues(alpha: _emptyOpacity);

  /// [filled] from [middle] to [at], on whichever side that is.
  static Rect between(double at, double middle) =>
      at < middle ? Rect.fromLTRB(at, 0, middle, 1) : Rect.fromLTRB(middle, 0, at, 1);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    Rect inReadingDirection(Rect shares) => Directionality.of(context) == TextDirection.rtl
        ? Rect.fromLTRB(1 - shares.right, 0, 1 - shares.left, 1)
        : shares;
    final markAt = middle ?? 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: TweenAnimationBuilder<Rect?>(
        tween: RectTween(end: filled),
        duration: isHeld || AppMotion.isReduced(context) ? Duration.zero : AppMotion.effectChange,
        curve: AppMotion.effectChangeCurve,
        builder: (context, filled, _) {
          final shown = inReadingDirection(filled!);
          return CustomPaint(
            painter: _FillPainter(
              filled: shown,
              fill: colors.primary,
              empty: emptyColor(context),
              mark: middle == null ? null : colors.onSurfaceVariant,
              markAt: inReadingDirection(Rect.fromLTRB(markAt, 0, markAt, 1)).left,
            ),
            child: builder(shown),
          );
        },
      ),
    );
  }
}

/// Pale while the effects are off, as the equalizer is, or while there is nothing to switch.
class Dimming extends StatelessWidget {
  const Dimming({super.key, required this.isDimmed, required this.child});

  final bool isDimmed;
  final Widget child;

  static const double _opacity = 0.55;

  @override
  Widget build(BuildContext context) => AnimatedOpacity(
    opacity: isDimmed ? _opacity : 1,
    duration: AppMotion.isReduced(context) ? Duration.zero : AppMotion.effectsDim,
    child: child,
  );
}

/// A tile's words, drawn twice, so they stay readable on the filled and on the empty part.
class TwoToneWords extends StatelessWidget {
  const TwoToneWords({super.key, required this.filled, required this.builder});

  /// Shares of the width, from the left.
  final Rect filled;
  final Widget Function(Color color, {required bool isOnFill}) builder;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      ClipPath(
        clipper: _FillClipper(filled, isInside: false),
        child: builder(context.colors.onSurface, isOnFill: false),
      ),
      Positioned.fill(
        child: ClipPath(
          clipper: _FillClipper(filled, isInside: true),
          child: builder(context.colors.onPrimary, isOnFill: true),
        ),
      ),
    ],
  );
}

/// A small tile's words: the icon and the amount over the name.
class SmallTileWords extends StatelessWidget {
  const SmallTileWords({
    super.key,
    required this.icon,
    required this.amount,
    required this.name,
    this.amountEnd = TileRoom.sidePadding,
  });

  final Widget icon;
  final Widget amount;
  final Widget name;

  /// How far [amount] keeps from the tile's end: more where the settings control sits. The control is
  /// at the top end only, so the name's row may reach under its column, and "Compressor" stays whole
  /// in landscape's three columns.
  final double amountEnd;

  static const double topPadding = 12;
  static const EdgeInsets padding = EdgeInsets.symmetric(
    horizontal: TileRoom.sidePadding,
    vertical: topPadding,
  );

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: TileGround.minHeight),
    child: Padding(
      padding: padding,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(end: amountEnd - TileRoom.sidePadding),
            child: Row(
              spacing: TileRoom.gap,
              children: [
                icon,
                Expanded(child: amount),
              ],
            ),
          ),
          name,
        ],
      ),
    ),
  );
}

/// The tile's ground. [filled] holds shares of the width.
class _FillPainter extends CustomPainter {
  const _FillPainter({
    required this.filled,
    required this.fill,
    required this.empty,
    required this.mark,
    required this.markAt,
  });

  final Rect filled;
  final Color fill;
  final Color empty;

  /// The middle: a short line at the top and the bottom, clear of the words.
  final Color? mark;
  final double markAt;

  static const Size _markSize = Size(2, 8);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = empty)
      ..drawRect(_scaled(filled, size), Paint()..color = fill);
    if (mark case final color?) {
      final left = markAt * size.width - _markSize.width / 2;
      final paint = Paint()..color = color;
      canvas
        ..drawRect(Offset(left, 0) & _markSize, paint)
        ..drawRect(Offset(left, size.height - _markSize.height) & _markSize, paint);
    }
  }

  @override
  bool shouldRepaint(_FillPainter old) =>
      old.filled != filled ||
      old.fill != fill ||
      old.empty != empty ||
      old.mark != mark ||
      old.markAt != markAt;
}

Rect _scaled(Rect shares, Size size) =>
    Rect.fromLTRB(shares.left * size.width, 0, shares.right * size.width, size.height);

/// Only the filled part, or only the rest.
class _FillClipper extends CustomClipper<Path> {
  const _FillClipper(this.filled, {required this.isInside});

  final Rect filled;
  final bool isInside;

  @override
  Path getClip(Size size) {
    final inside = _scaled(filled, size);
    if (isInside) return Path()..addRect(inside);
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(inside);
  }

  @override
  bool shouldReclip(_FillClipper old) => old.filled != filled || old.isInside != isInside;
}
