import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import 'trim_selection.dart';
import 'trim_viewport.dart';
import 'trim_wave_touch.dart';
import 'trim_waveform_painters.dart';
import 'waveform_bars.dart';

/// The whole song between the zoom buttons, with a frame round the part in view once zoomed in.
/// Drag the frame, or touch a place to go there.
class TrimStrip extends StatefulWidget {
  const TrimStrip({
    super.key,
    required this.bars,
    required this.selection,
    required this.viewport,
    required this.onTouched,
    required this.onScrolled,
  });

  final WaveformBars bars;
  final TrimSelection selection;
  final TrimViewport viewport;
  final VoidCallback onTouched;
  final ValueChanged<TrimViewport> onScrolled;

  @override
  State<TrimStrip> createState() => _TrimStripState();
}

class _TrimStripState extends State<TrimStrip> {
  static const double _frameInset = 8;
  static const double _frameMinWidth = 10;
  static const double _frameLine = 2;
  static const Duration _frameFade = Duration(milliseconds: 150);

  double _width = 0;

  /// The finger that scrolls, and how far (in ms) it is from the left side of the part in view.
  int? _pointer;
  double _grabbedMs = 0;

  double _msAt(Offset at) => _width == 0 ? 0 : at.dx / _width * widget.viewport.durationMs;

  void _onDown(int pointer, Offset at) {
    if (_pointer != null) return;
    _pointer = pointer;
    widget.onTouched();
    final viewport = widget.viewport;
    final ms = _msAt(at);
    if (ms >= viewport.fromMs && ms <= viewport.toMs) {
      _grabbedMs = ms - viewport.fromMs;
      return;
    }
    final moved = viewport.show(fromMs: ms - viewport.spanMs / 2);
    _grabbedMs = ms - moved.fromMs;
    widget.onScrolled(moved);
  }

  void _onMove(int pointer, Offset at) {
    if (pointer != _pointer) return;
    widget.onScrolled(widget.viewport.show(fromMs: _msAt(at) - _grabbedMs));
  }

  void _onUp(int pointer, {required bool isCancelled}) {
    if (pointer == _pointer) _pointer = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewport = widget.viewport;
    String valueOf(TrimViewport view) => l10n.trimSongRange(
      view.formatTime(view.fromMs, l10n.localeName),
      view.formatTime(view.toMs, l10n.localeName),
    );
    final earlier = viewport.scrolledBy(-TrimViewport.scrollStep);
    final later = viewport.scrolledBy(TrimViewport.scrollStep);
    return Semantics(
      container: true,
      slider: true,
      enabled: viewport.isZoomed,
      label: l10n.trimSongInView,
      value: valueOf(viewport),
      increasedValue: viewport.isZoomed ? valueOf(later) : null,
      decreasedValue: viewport.isZoomed ? valueOf(earlier) : null,
      onIncrease: viewport.isZoomed ? () => widget.onScrolled(later) : null,
      onDecrease: viewport.isZoomed ? () => widget.onScrolled(earlier) : null,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        gestures: {
          TouchAreaRecognizer: GestureRecognizerFactoryWithHandlers<TouchAreaRecognizer>(
            TouchAreaRecognizer.new,
            (recognizer) => recognizer
              ..takes = ((_) => widget.viewport.isZoomed)
              ..onDown = _onDown
              ..onMove = _onMove
              ..onUp = _onUp,
          ),
        },
        child: SizedBox(
          height: AppSizes.minTouchTarget,
          child: LayoutBuilder(
            builder: (context, constraints) {
              _width = constraints.maxWidth;
              return _strip(context);
            },
          ),
        ),
      ),
    );
  }

  Widget _strip(BuildContext context) {
    final viewport = widget.viewport;
    final colors = context.colors;
    final frameWidth = (viewport.spanMs / viewport.durationMs * _width).clamp(
      _frameMinWidth,
      _width,
    );
    final frameLeft = (viewport.fromMs / viewport.durationMs * _width).clamp(
      0.0,
      _width - frameWidth,
    );
    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: TrimStripPainter(
                bars: widget.bars,
                selection: widget.selection,
                colors: colors,
              ),
            ),
          ),
        ),
        Positioned(
          left: frameLeft,
          top: _frameInset,
          bottom: _frameInset,
          width: frameWidth,
          child: AnimatedOpacity(
            opacity: viewport.isZoomed ? 1 : 0,
            duration: AppMotion.isReduced(context) ? Duration.zero : _frameFade,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: AppRadii.chipRadius,
                border: Border.all(color: colors.onSurface, width: _frameLine),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
