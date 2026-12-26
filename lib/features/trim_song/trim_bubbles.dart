import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import 'trim_selection.dart';
import 'trim_text.dart';
import 'trim_viewport.dart';
import 'trim_wave_touch.dart';

/// The times above the waveform: of a handle while it (or the kept part) is dragged, and of the
/// playhead while a preview plays.
class TrimBubbles extends StatelessWidget {
  const TrimBubbles({
    super.key,
    required this.selection,
    required this.viewport,
    required this.drag,
    required this.playingMs,
  });

  final TrimSelection selection;
  final TrimViewport viewport;
  final TrimDrag? drag;

  /// Null: no preview plays.
  final double? playingMs;

  /// How far a bubble's lower side is above the waveform.
  static const double _handleGap = 10;
  static const double _playheadGap = 14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final localeName = AppLocalizations.of(context).localeName;
    final playing = playingMs;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            for (final edge in TrimEdge.values)
              _place(
                selection.msOf(edge),
                _handleGap,
                _HandleBubble(
                  text: formatTrimTime(selection.msOf(edge), localeName),
                  isShown: playing == null && _isDragged(edge) && _shows(selection.msOf(edge)),
                ),
              ),
            if (playing != null && _shows(playing))
              _place(
                playing,
                _playheadGap,
                _Bubble(
                  text: formatTrimTime(playing, localeName),
                  verticalPadding: 2,
                  color: colors.primary,
                  textColor: colors.onPrimary,
                ),
              ),
          ],
        ),
      ),
    );
  }

  bool _shows(num ms) => viewport.contains(ms);

  bool _isDragged(TrimEdge edge) =>
      drag == TrimDrag.kept || drag == (edge == TrimEdge.start ? TrimDrag.start : TrimDrag.end);

  Widget _place(num ms, double gap, Widget bubble) => CustomSingleChildLayout(
    delegate: _AboveWave(fraction: viewport.fractionOf(ms).clamp(0.0, 1.0), gap: gap),
    child: bubble,
  );
}

/// Centres the bubble over its moment, but keeps it on the screen.
class _AboveWave extends SingleChildLayoutDelegate {
  _AboveWave({required this.fraction, required this.gap});

  final double fraction;
  final double gap;

  /// The bubble may reach this far past the waveform's sides.
  static const double _sideRoom = 20;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => const BoxConstraints();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final rightmost = size.width + _sideRoom - childSize.width;
    final left = fraction * size.width - childSize.width / 2;
    return Offset(
      rightmost < -_sideRoom ? -_sideRoom : left.clamp(-_sideRoom, rightmost),
      -gap - childSize.height,
    );
  }

  @override
  bool shouldRelayout(_AboveWave old) => old.fraction != fraction || old.gap != gap;
}

class _HandleBubble extends StatelessWidget {
  const _HandleBubble({required this.text, required this.isShown});

  final String text;
  final bool isShown;

  static const Duration _fade = Duration(milliseconds: 150);
  static const double _rise = 4;

  @override
  Widget build(BuildContext context) {
    final isReduced = AppMotion.isReduced(context);
    final colors = context.colors;
    return AnimatedOpacity(
      opacity: isShown ? 1 : 0,
      duration: isReduced ? Duration.zero : _fade,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: isShown ? 0 : _rise),
        duration: isReduced ? Duration.zero : AppMotion.standard.settleDuration,
        curve: AppMotion.standard.curve,
        builder: (context, dy, child) => Transform.translate(offset: Offset(0, dy), child: child),
        child: _Bubble(
          text: text,
          verticalPadding: 3,
          color: colors.inverseSurface,
          textColor: colors.onInverseSurface,
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.verticalPadding,
    required this.color,
    required this.textColor,
  });

  final String text;
  final double verticalPadding;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: verticalPadding),
    decoration: BoxDecoration(color: color, borderRadius: AppRadii.chipRadius),
    child: Text(text, maxLines: 1, style: TrimText.bubble.copyWith(color: textColor)),
  );
}
