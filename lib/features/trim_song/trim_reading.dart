import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import 'trim_parts.dart';
import 'trim_waveform.dart';

/// While the song is read: an even row of bars with a light running over it, and "Reading the
/// song…" (`.tr-skel`, `.tr-reading`).
class TrimReading extends StatefulWidget {
  const TrimReading({super.key, required this.measures});

  final TrimWaveMeasures measures;

  @override
  State<TrimReading> createState() => _TrimReadingState();
}

class _TrimReadingState extends State<TrimReading> with SingleTickerProviderStateMixin {
  late final AnimationController _light = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    AppMotion.isReduced(context) ? _light.stop() : _light.repeat();
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final muted = colors.onSurfaceVariant;
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            trimWaveSideMargin,
            widget.measures.above,
            trimWaveSideMargin,
            0,
          ),
          child: RepaintBoundary(
            child: CustomPaint(
              size: Size(double.infinity, widget.measures.height),
              painter: _ReadingPainter(light: _light, colors: colors),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 18, AppSpacing.textSide, 0),
          child: Semantics(
            liveRegion: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TrimSpinner(color: muted),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    AppLocalizations.of(context).trimSongReading,
                    style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ReadingPainter extends CustomPainter {
  _ReadingPainter({required this.light, required this.colors}) : super(repaint: light);

  final Animation<double> light;
  final ColorScheme colors;

  static const double _radius = 12;
  static const double _barsInset = 0.34;
  static const double _barWidth = 2;
  static const double _barStep = 4;
  static const double _barAlpha = 0.16;
  static const double _lightAlpha = 0.55;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas
      ..clipRRect(RRect.fromRectAndRadius(box, const Radius.circular(_radius)))
      ..drawRect(box, Paint()..color = colors.surfaceContainer);
    final bar = Paint()..color = colors.onSurface.withValues(alpha: _barAlpha);
    final top = size.height * _barsInset;
    for (var x = 0.0; x < size.width; x += _barStep) {
      canvas.drawRect(Rect.fromLTRB(x, top, x + _barWidth, size.height - top), bar);
    }
    // From one width left of the box to one width right of it; still: out of sight.
    final progress = Curves.easeInOut.transform(light.value);
    final glow = box.translate((2 * progress - 1) * size.width, 0);
    final clear = colors.surface.withValues(alpha: 0);
    canvas.drawRect(
      glow,
      Paint()
        ..shader = LinearGradient(
          colors: [
            clear,
            colors.surface.withValues(alpha: _lightAlpha),
            clear,
          ],
        ).createShader(glow),
    );
  }

  @override
  bool shouldRepaint(_ReadingPainter old) => old.colors != colors || old.light != light;
}
