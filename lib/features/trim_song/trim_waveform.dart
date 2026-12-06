import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import 'trim_selection.dart';

/// The waveform's height, and how far its ends sit in from the sides so a handle at either end
/// still has half its touch target on screen.
const double trimWaveformHeight = 128;
const double _handleTouchWidth = AppSizes.minTouchTarget;
const double _sideInset = _handleTouchWidth / 2;
const double _handleLineWidth = 3;
const double _knobWidth = 16;
const double _knobHeight = 28;
const double _barGap = 1;

/// How much the cut parts are dimmed.
const double _cutAlpha = 0.28;

/// The whole song's waveform with the kept part in the primary colour, the cut parts dimmed, and
/// two handles (start, end) to drag. Each handle has a 48 dp touch target and is a slider for
/// screen readers (0.1 s per step).
class TrimWaveform extends StatelessWidget {
  const TrimWaveform({
    super.key,
    required this.peaks,
    required this.selection,
    required this.onStartChanged,
    required this.onEndChanged,
    required this.stepMs,
    this.isEnabled = true,
  });

  final List<double> peaks;
  final TrimSelection selection;
  final ValueChanged<int> onStartChanged;
  final ValueChanged<int> onEndChanged;

  /// A handle's keyboard and screen-reader step, and the grid a dragged handle snaps to
  /// (`trimSong.smallStepMs` in `assets/config/tuning.json`).
  final int stepMs;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return SizedBox(
      height: trimWaveformHeight,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final trackWidth = constraints.maxWidth - 2 * _sideInset;
          final duration = selection.durationMs <= 0 ? 1 : selection.durationMs;
          double xOf(int ms) => _sideInset + trackWidth * ms / duration;
          int msPerDx(double dx) => (dx / trackWidth * duration).round();
          return Stack(
            children: [
              Positioned.fill(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    painter: _WaveformPainter(
                      peaks: peaks,
                      startFraction: selection.startMs / duration,
                      endFraction: selection.endMs / duration,
                      kept: colors.primary,
                      cut: colors.onSurfaceVariant.withValues(alpha: _cutAlpha),
                      inset: _sideInset,
                    ),
                  ),
                ),
              ),
              _Handle(
                key: const ValueKey('trim-start-handle'),
                left: xOf(selection.startMs) - _handleTouchWidth / 2,
                label: l10n.trimSongStartHandle(formatTrimTime(selection.startMs)),
                color: colors.primary,
                isEnabled: isEnabled,
                positionMs: selection.startMs,
                msPerDx: msPerDx,
                stepMs: stepMs,
                onChanged: onStartChanged,
              ),
              _Handle(
                key: const ValueKey('trim-end-handle'),
                left: xOf(selection.endMs) - _handleTouchWidth / 2,
                label: l10n.trimSongEndHandle(formatTrimTime(selection.endMs)),
                color: colors.primary,
                isEnabled: isEnabled,
                positionMs: selection.endMs,
                msPerDx: msPerDx,
                stepMs: stepMs,
                onChanged: onEndChanged,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One handle: a line the waveform's height with a knob in the middle, dragged sideways. The
/// drag adds up from where it started, so the handle follows the finger even when it stops at
/// the 1 s minimum.
class _Handle extends StatefulWidget {
  const _Handle({
    super.key,
    required this.left,
    required this.label,
    required this.color,
    required this.isEnabled,
    required this.positionMs,
    required this.msPerDx,
    required this.stepMs,
    required this.onChanged,
  });

  final double left;
  final String label;
  final Color color;
  final bool isEnabled;
  final int positionMs;
  final int Function(double dx) msPerDx;
  final int stepMs;
  final ValueChanged<int> onChanged;

  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState extends State<_Handle> {
  int _dragStartMs = 0;
  double _dragDx = 0;

  @override
  Widget build(BuildContext context) {
    final knobColor = widget.color;
    return Positioned(
      left: widget.left,
      top: 0,
      bottom: 0,
      width: _handleTouchWidth,
      child: Semantics(
        label: widget.label,
        slider: true,
        enabled: widget.isEnabled,
        onIncrease: widget.isEnabled
            ? () => widget.onChanged(widget.positionMs + widget.stepMs)
            : null,
        onDecrease: widget.isEnabled
            ? () => widget.onChanged(widget.positionMs - widget.stepMs)
            : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: widget.isEnabled
              ? (_) {
                  _dragStartMs = widget.positionMs;
                  _dragDx = 0;
                }
              : null,
          onHorizontalDragUpdate: widget.isEnabled
              ? (details) {
                  _dragDx += details.delta.dx;
                  // Snapped to 0.1 s, so the times shown (0:06.0) are the times cut.
                  final ms = _dragStartMs + widget.msPerDx(_dragDx);
                  widget.onChanged((ms / widget.stepMs).round() * widget.stepMs);
                }
              : null,
          child: Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(width: _handleLineWidth, color: knobColor),
                Container(
                  width: _knobWidth,
                  height: _knobHeight,
                  decoration: BoxDecoration(
                    color: knobColor,
                    borderRadius: BorderRadius.circular(_knobWidth / 2),
                    // An outline in the page colour keeps the knob visible over the kept bars.
                    border: Border.all(color: context.colors.surface, width: 2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({
    required this.peaks,
    required this.startFraction,
    required this.endFraction,
    required this.kept,
    required this.cut,
    required this.inset,
  });

  final List<double> peaks;
  final double startFraction;
  final double endFraction;
  final Color kept;
  final Color cut;
  final double inset;

  @override
  void paint(Canvas canvas, Size size) {
    if (peaks.isEmpty) return;
    final width = size.width - 2 * inset;
    final slice = width / peaks.length;
    final barWidth = (slice - _barGap).clamp(1.0, double.infinity);
    final middle = size.height / 2;
    final keptPaint = Paint()..color = kept;
    final cutPaint = Paint()..color = cut;
    // Scaled to the loudest bin, so a quiet song still shows its shape.
    final loudest = peaks.reduce((a, b) => a > b ? a : b);
    final scale = loudest > 0 ? 1 / loudest : 1.0;
    for (var i = 0; i < peaks.length; i++) {
      final centre = (i + 0.5) / peaks.length;
      final isKept = centre >= startFraction && centre <= endFraction;
      // A floor of 1 dp keeps silence visible as a line.
      final half = (peaks[i] * scale * (middle - 2)).clamp(0.5, middle);
      canvas.drawRect(
        Rect.fromLTRB(
          inset + i * slice,
          middle - half,
          inset + i * slice + barWidth,
          middle + half,
        ),
        isKept ? keptPaint : cutPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.peaks != peaks ||
      old.startFraction != startFraction ||
      old.endFraction != endFraction ||
      old.kept != kept ||
      old.cut != cut;
}
