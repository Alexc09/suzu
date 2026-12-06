import 'package:flutter/material.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/lyrics/lyrics_models.dart';
import '../../../data/lyrics/lyrics_timing.dart';

/// The text style of synced lyric lines below it: [AppLyricsText.line] unless a page sets a
/// bigger one (Lyrics first: 27/34).
class LyricLineStyle extends InheritedWidget {
  const LyricLineStyle({super.key, required this.style, required super.child});

  final TextStyle style;

  static TextStyle of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LyricLineStyle>()?.style ??
      AppLyricsText.line;

  @override
  bool updateShouldNotify(LyricLineStyle oldWidget) => oldWidget.style != style;
}

/// Where a line is relative to the song (design `.ll`, `.ll.cur`, `.ll.past`).
enum LyricLinePlace { past, current, upcoming }

/// Line opacities (spec §4.10 Lyrics view; design `--dim`).
abstract final class LyricLineOpacity {
  static const double upcoming = 0.34;
  static const double past = 0.26;

  /// The not-yet-sung part of a word in the current karaoke line.
  static const double karaokeUnsung = 0.40;
  static const double translation = 0.30;

  /// Gap dots start this lit and fill to fully lit as their third of the gap passes.
  static const double gapDotStart = 0.30;
}

/// Colour change between line places (design: 280 ms ease-out).
const Duration _lineColourChange = Duration(milliseconds: 280);

/// One synced lyric line, or an instrumental gap's three dots. Tapping it seeks to it.
///
/// [position] is the song position, listened to only by the current line (word fill, gap
/// progress), so other lines never rebuild per frame.
class LyricLineView extends StatelessWidget {
  const LyricLineView({
    super.key,
    required this.line,
    required this.place,
    required this.position,
    required this.songDurationMs,
    required this.showsTranslation,
    required this.isKaraokeOn,
    required this.onTap,
  });

  final LyricLine line;
  final LyricLinePlace place;
  final ValueNotifier<int> position;
  final int songDurationMs;
  final bool showsTranslation;
  final bool isKaraokeOn;
  final VoidCallback onTap;

  static const double _verticalPadding = 10;
  static const double _sidePadding = 12;

  bool get _isCurrent => place == LyricLinePlace.current;

  @override
  Widget build(BuildContext context) {
    final onSurface = context.colors.onSurface;
    final textColor = switch (place) {
      LyricLinePlace.current => onSurface,
      LyricLinePlace.past => onSurface.withValues(alpha: LyricLineOpacity.past),
      LyricLinePlace.upcoming => onSurface.withValues(
        alpha: LyricLineOpacity.upcoming,
      ),
    };
    final duration = AppMotion.isReduced(context)
        ? AppMotion.reducedMotionFade
        : _lineColourChange;
    final Widget content;
    if (line.isGap) {
      content = _GapDots(
        isCurrent: _isCurrent,
        color: textColor,
        // Only the current gap follows the song.
        progress: _isCurrent ? position : null,
        line: line,
        songDurationMs: songDurationMs,
      );
    } else {
      final translation = line.translation;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isCurrent && isKaraokeOn && line.hasWordTiming)
            _KaraokeText(line: line, position: position)
          else
            AnimatedDefaultTextStyle(
              duration: duration,
              curve: Curves.easeOut,
              style: LyricLineStyle.of(context).copyWith(color: textColor),
              child: Text(line.text),
            ),
          if (showsTranslation && translation != null) ...[
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: duration,
              style: AppLyricsText.translation.copyWith(
                color: _isCurrent
                    ? context.colors.onSurfaceVariant
                    : onSurface.withValues(alpha: LyricLineOpacity.translation),
              ),
              child: Text(translation),
            ),
          ],
        ],
      );
    }
    return Semantics(
      button: true,
      label: line.isGap
          ? AppLocalizations.of(context).lyricsInstrumentalGap(
              formatSongDuration(Duration(milliseconds: line.startMs)),
            )
          : null,
      excludeSemantics: line.isGap,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.cardRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: _sidePadding,
              vertical: _verticalPadding,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: content,
            ),
          ),
        ),
      ),
    );
  }
}

/// The current line with karaoke on: each word fills left to right as it is sung
/// (spec §6.18: fill = (now − word start) / (word end − word start)).
class _KaraokeText extends StatelessWidget {
  const _KaraokeText({required this.line, required this.position});

  final LyricLine line;
  final ValueNotifier<int> position;

  @override
  Widget build(BuildContext context) {
    final onSurface = context.colors.onSurface;
    final unsung = onSurface.withValues(alpha: LyricLineOpacity.karaokeUnsung);
    // Words are painted white and coloured by their mask.
    final style = LyricLineStyle.of(context).copyWith(color: Colors.white);
    return Text.rich(
      TextSpan(
        children: [
          for (final word in line.words)
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: ValueListenableBuilder<int>(
                valueListenable: position,
                builder: (context, positionMs, child) => LyricWordFill(
                  fill: wordFill(word, positionMs),
                  sungColor: onSurface,
                  unsungColor: unsung,
                  child: child!,
                ),
                // The paragraph already scales its inline widgets by the text size setting.
                child: Text(
                  word.text,
                  style: style,
                  textScaler: TextScaler.noScaling,
                ),
              ),
            ),
        ],
      ),
      // The words carry the line's text for screen readers.
      semanticsLabel: line.text,
    );
  }
}

/// One karaoke word, coloured left to right up to [fill] (0 to 1).
class LyricWordFill extends StatelessWidget {
  const LyricWordFill({
    super.key,
    required this.fill,
    required this.sungColor,
    required this.unsungColor,
    required this.child,
  });

  final double fill;
  final Color sungColor;
  final Color unsungColor;
  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.srcIn,
    shaderCallback: (bounds) => LinearGradient(
      colors: [sungColor, sungColor, unsungColor, unsungColor],
      stops: [0, fill, fill, 1],
    ).createShader(bounds),
    child: child,
  );
}

/// An instrumental gap: three dots that fill as the gap passes and gently pulse while it is
/// the current line (design `.ll.gap`; no pulse when Android's animations are off).
class _GapDots extends StatefulWidget {
  const _GapDots({
    required this.isCurrent,
    required this.color,
    required this.progress,
    required this.line,
    required this.songDurationMs,
  });

  final bool isCurrent;
  final Color color;
  final ValueNotifier<int>? progress;
  final LyricLine line;
  final int songDurationMs;

  @override
  State<_GapDots> createState() => _GapDotsState();
}

class _GapDotsState extends State<_GapDots>
    with SingleTickerProviderStateMixin {
  static const double _dotSize = 10;
  static const double _dotGap = 8;

  /// The row is as tall as one line of text (design: 51 with padding).
  static const double _height = 31;
  static const Duration _pulsePeriod = Duration(milliseconds: 1600);
  static const Duration _pulseStagger = Duration(milliseconds: 160);
  static const double _pulseScale = 1.25;

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: _pulsePeriod,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updatePulse();
  }

  @override
  void didUpdateWidget(_GapDots oldWidget) {
    super.didUpdateWidget(oldWidget);
    _updatePulse();
  }

  void _updatePulse() {
    final shouldPulse = widget.isCurrent && !AppMotion.isReduced(context);
    if (shouldPulse && !_pulse.isAnimating) {
      _pulse.repeat();
    } else if (!shouldPulse && _pulse.isAnimating) {
      _pulse.stop();
      _pulse.value = 0;
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  /// The pulse of dot [index]: 1 → [_pulseScale] → 1 over the period, each dot a little later.
  double _scaleOf(int index) {
    final offset =
        _pulseStagger.inMicroseconds / _pulsePeriod.inMicroseconds * index;
    final t = (_pulse.value - offset) % 1;
    final wave = t < 0.5 ? t * 2 : (1 - t) * 2;
    return 1 + (_pulseScale - 1) * Curves.easeInOut.transform(wave);
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = context.colors.onSurface;
    return SizedBox(
      height: _height,
      child: AnimatedBuilder(
        animation: Listenable.merge([_pulse, ?widget.progress]),
        builder: (context, _) {
          final progress = widget.progress;
          final gap = progress == null
              ? 0.0
              : gapProgress(
                  widget.line,
                  progress.value,
                  songDurationMs: widget.songDurationMs,
                );
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < 3; index++) ...[
                if (index > 0) const SizedBox(width: _dotGap),
                Transform.scale(
                  scale: widget.isCurrent ? _scaleOf(index) : 1,
                  child: Container(
                    width: _dotSize,
                    height: _dotSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.isCurrent
                          ? onSurface.withValues(
                              alpha:
                                  LyricLineOpacity.gapDotStart +
                                  (1 - LyricLineOpacity.gapDotStart) *
                                      (gap * 3 - index).clamp(0.0, 1.0),
                            )
                          : widget.color,
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
