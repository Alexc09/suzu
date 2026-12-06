import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../widgets/song_cover.dart';
import 'undo_countdown.dart';

/// The floating Undo cards after "Delete from phone" (design tonal-select.js `showUndo`,
/// tonal-select.css `.ut-1`, `.ut-2`). The user's pick: one song whose row is not on screen gets
/// the [DeleteUndoSlimCard]; several songs get the [DeleteUndoTimerCard]. Both stay
/// [AppMotion.deleteUndoCard], wait while touched or focused ([UndoCountdown]) and then call
/// [onTimeout]. The app shows them inside a floating snackbar, which also swipes them away.

/// Style 1 "Slim": cover · **Deleted** “Title” · Undo, on one line.
class DeleteUndoSlimCard extends StatelessWidget {
  const DeleteUndoSlimCard({
    super.key,
    required this.covers,
    required this.title,
    required this.count,
    required this.onUndo,
    required this.onTimeout,
  });

  /// The deleted songs' covers, first song first (at most 3 are drawn).
  final List<CoverArt> covers;

  /// The song's title when one song was deleted; null for several.
  final String? title;

  /// How many songs were deleted.
  final int count;
  final VoidCallback onUndo;
  final VoidCallback onTimeout;

  static const double _coverBox = 40;
  static const double _coverRadius = 8;
  static const double _gap = 12;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(8, 6, 6, 6);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final what = _what(l10n, title, count);
    return UndoCountdown(
      duration: AppMotion.deleteUndoCard,
      onTimeout: onTimeout,
      builder: (context, _) => _CardFrame(
        padding: _padding,
        child: Row(
          children: [
            _CoverStack(covers: covers, box: _coverBox, radius: _coverRadius),
            const SizedBox(width: _gap),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: l10n.deleteUndoDeleted, style: textTheme.titleSmall),
                    const TextSpan(text: ' '),
                    TextSpan(text: title == null ? what : l10n.deleteUndoQuotedTitle(what)),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(color: colors.onSurface),
              ),
            ),
            const SizedBox(width: _gap),
            _UndoPill(label: l10n.deleteUndoButtonLabel(what), onPressed: onUndo),
          ],
        ),
      ),
    );
  }
}

/// Style 2 "Card + timer": a cover stack, "Deleted" / the song or "3 songs" / "Until the ring
/// runs out", and an Undo pill with a ring round it that runs out with the time left.
class DeleteUndoTimerCard extends StatelessWidget {
  const DeleteUndoTimerCard({
    super.key,
    required this.covers,
    required this.title,
    required this.count,
    required this.onUndo,
    required this.onTimeout,
  });

  /// The deleted songs' covers, first song first (at most 3 are drawn).
  final List<CoverArt> covers;

  /// The song's title when one song was deleted; null for several.
  final String? title;

  /// How many songs were deleted.
  final int count;
  final VoidCallback onUndo;
  final VoidCallback onTimeout;

  static const double _coverBox = 52;
  static const double _coverRadius = 10;
  static const double _gap = 14;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(14, 12, 10, 12);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final what = _what(l10n, title, count);
    final isReduced = AppMotion.isReduced(context);
    return UndoCountdown(
      duration: AppMotion.deleteUndoCard,
      onTimeout: onTimeout,
      builder: (context, elapsed) => _CardFrame(
        padding: _padding,
        child: Row(
          children: [
            _CoverStack(covers: covers, box: _coverBox, radius: _coverRadius),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l10n.deleteUndoDeleted,
                    style: textTheme.titleSmall?.copyWith(color: colors.onSurface),
                  ),
                  Text(
                    what,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(color: colors.onSurface),
                  ),
                  Text(
                    l10n.deleteUndoRingHint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _gap),
            CustomPaint(
              foregroundPainter: UndoRingPainter(
                elapsed: elapsed,
                duration: AppMotion.deleteUndoCard,
                isStepped: isReduced,
                trackColor: colors.outline.withValues(alpha: UndoRingPainter.trackOpacity),
                color: colors.primary,
              ),
              child: Padding(
                padding: const EdgeInsets.all(UndoRingPainter.gap),
                child: _UndoPill(label: l10n.deleteUndoButtonLabel(what), onPressed: onUndo),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The card's name for what was deleted: the title, or "3 songs".
String _what(AppLocalizations l10n, String? title, int count) =>
    title ?? l10n.deleteUndoSongCount(count);

/// The Card look shared by both styles: surface, radius 16, shadow and a faint outline. It rises
/// and grows a little as it comes in (not when Android's animations are off).
class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.padding, required this.child});

  final EdgeInsetsGeometry padding;
  final Widget child;

  static const double _outlineOpacity = 0.45;
  static const double _enterRise = 16;
  static const double _enterScale = 0.96;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: colors.outline.withValues(alpha: _outlineOpacity)),
        boxShadow: AppColors.of(context).shadows,
      ),
      child: Padding(padding: padding, child: child),
    );
    if (AppMotion.isReduced(context)) return card;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppMotion.bouncy.settleDuration,
      curve: AppMotion.bouncy.curve,
      builder: (context, shown, child) => Transform.translate(
        offset: Offset(0, _enterRise * (1 - shown)),
        child: Transform.scale(scale: _enterScale + (1 - _enterScale) * shown, child: child),
      ),
      child: card,
    );
  }
}

/// Up to 3 covers in a [box]: one fills it; with more, each next one sits 4 right, 4 up and
/// turned 5° further, behind the one before (design `.ut-covers`, `.ut-cv`).
class _CoverStack extends StatelessWidget {
  const _CoverStack({required this.covers, required this.box, required this.radius});

  final List<CoverArt> covers;
  final double box;
  final double radius;

  static const int _maxCovers = 3;
  static const double _step = 4;
  static const double _turnDegrees = 5;
  static const double _ringWidth = 2;
  static const double _fadeOpacity = 0.3;

  // With 2 or more covers each one is inset (top 4, end 8) to leave room for the fan.
  static const double _stackInsetTop = 4;
  static const double _stackInsetEnd = 8;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shown = covers.take(_maxCovers).toList();
    final isStack = shown.length > 1;
    final size = isStack ? box - _stackInsetEnd : box;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: box,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The first cover is drawn last, so it lies on top.
            for (var k = shown.length - 1; k >= 0; k--)
              PositionedDirectional(
                start: 0,
                top: isStack ? _stackInsetTop : 0,
                child: Transform.translate(
                  offset: Offset(_step * k, -_step * k),
                  child: Transform.rotate(
                    angle: k * _turnDegrees * math.pi / 180,
                    // The surface-coloured ring sits behind the cover, like the design's CSS
                    // box-shadow; drawn in front, it hid the covers and left an empty space
                    // (review R1-B17).
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(radius),
                        boxShadow: [BoxShadow(color: colors.surface, spreadRadius: _ringWidth)],
                      ),
                      child: DecoratedBox(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(radius),
                          color: colors.surface.withValues(alpha: _fadeOpacity),
                        ),
                        child: SongCover(art: shown[k], size: size, radius: radius),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The Undo pill: primary, 44 high, fully rounded (design `.ut-pill`).
class _UndoPill extends StatelessWidget {
  const _UndoPill({required this.label, required this.onPressed});

  /// What a screen reader says: "Undo: put back Paper Lanterns".
  final String label;
  final VoidCallback onPressed;

  static const double _height = 44;
  static const double _sidePadding = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        minimumSize: const Size(0, _height),
        padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
        shape: const StadiumBorder(),
        textStyle: Theme.of(context).textTheme.labelLarge,
        // The design's pill is 44 high (it sits in a slim card); no invisible 48 dp margin.
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(AppLocalizations.of(context).undo, semanticsLabel: label),
    );
  }
}

/// The timer ring round the Undo pill (design `.ut-ring`): a faint full track and a primary
/// stroke that shrinks from full to nothing over [duration]. Under reduced motion it moves in
/// whole-second steps.
class UndoRingPainter extends CustomPainter {
  UndoRingPainter({
    required this.elapsed,
    required this.duration,
    required this.isStepped,
    required this.trackColor,
    required this.color,
  }) : super(repaint: elapsed);

  /// 0 → 1 as the time runs out.
  final Animation<double> elapsed;
  final Duration duration;
  final bool isStepped;
  final Color trackColor;
  final Color color;

  /// Space between the pill and the outside of the ring.
  static const double gap = 4;
  static const double strokeWidth = 3;
  static const double trackOpacity = 0.55;

  /// The share of the ring still drawn after [elapsedFraction] of [duration]. Stepped: it drops
  /// at the end of each whole second, like the design's CSS `steps(8, end)`.
  static double remainingFraction(
    double elapsedFraction, {
    required Duration duration,
    required bool isStepped,
  }) {
    final used = elapsedFraction.clamp(0.0, 1.0);
    if (!isStepped) return 1 - used;
    final seconds = math.max(1, duration.inSeconds);
    return 1 - (used * seconds).floor() / seconds;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final inset = strokeWidth / 2;
    final rect = (Offset.zero & size).deflate(inset);
    final ring = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.shortestSide / 2)));
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(ring, stroke..color = trackColor);
    final remaining = remainingFraction(elapsed.value, duration: duration, isStepped: isStepped);
    if (remaining <= 0) return;
    final PathMetric metric = ring.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * remaining), stroke..color = color);
  }

  @override
  bool shouldRepaint(UndoRingPainter oldDelegate) =>
      oldDelegate.elapsed != elapsed ||
      oldDelegate.isStepped != isStepped ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.color != color ||
      oldDelegate.duration != duration;
}
