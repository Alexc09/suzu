import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../platform/models.dart';
import 'song_loudness_wording.dart';

/// The Loudness card's scale (design `.loud-scale`), from quiet to loud: a ring for the file, a dot
/// for the song after levelling, a line for the target. What the levelling limit leaves out is
/// dashed. Hidden from screen readers: the card's sentence says it all.
class SongLoudnessScale extends StatelessWidget {
  const SongLoudnessScale({super.key, required this.song, required this.afterLabel});

  final LevelledSong song;

  /// The key's words for the dot.
  final String afterLabel;

  /// The design draws the target line 8 above the 4 dp track and 8 below it.
  static const double _barHeight = 20;
  static const double _topGap = 16;
  static const double _keyItemGap = 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final small = Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant);
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: _topGap),
          SizedBox(
            height: _barHeight,
            child: CustomPaint(
              painter: _ScalePainter(
                fileLufs: song.loudnessLufs,
                afterLufs: song.isLevellingOn ? song.loudnessLufs + song.gainDb : null,
                targetLufs: song.targetLufs,
                colors: colors,
                isRtl: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(child: Text(l10n.songInfoLoudnessScaleQuieter, style: small)),
              Flexible(child: Text(l10n.songInfoLoudnessScaleLouder, style: small)),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: _keyItemGap,
            runSpacing: AppSpacing.xs,
            children: [
              _KeyItem(mark: _KeyMark.file, label: l10n.songInfoLoudnessKeyFile),
              if (song.isLevellingOn) _KeyItem(mark: _KeyMark.after, label: afterLabel),
              _KeyItem(mark: _KeyMark.target, label: l10n.songInfoLoudnessKeyTarget),
            ],
          ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }
}

const double _ringWidth = 2;
const double _targetWidth = 2;

class _ScalePainter extends CustomPainter {
  const _ScalePainter({
    required this.fileLufs,
    required this.afterLufs,
    required this.targetLufs,
    required this.colors,
    required this.isRtl,
  });

  final double fileLufs;

  /// Null while levelling is off.
  final double? afterLufs;
  final double targetLufs;
  final ColorScheme colors;
  final bool isRtl;

  /// The ends of the scale; louder and quieter values are held there.
  static const double _quietestLufs = -30;
  static const double _loudestLufs = -5;

  static const double _trackHeight = 4;
  static const double _trackOpacity = 0.7;
  static const double _dotRadius = 7;
  static const double _haloWidth = 2;
  static const double _dash = 4;
  static const double _dashHeight = 2;
  static const double _dashOpacity = 0.7;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    double xOf(double lufs) {
      final share = ((lufs - _quietestLufs) / (_loudestLufs - _quietestLufs)).clamp(0.0, 1.0);
      return _dotRadius + (isRtl ? 1 - share : share) * (size.width - 2 * _dotRadius);
    }

    void bar(double from, double to, double height, Color color) => canvas.drawRRect(
      RRect.fromLTRBR(
        math.min(from, to),
        middle - height / 2,
        math.max(from, to),
        middle + height / 2,
        Radius.circular(height / 2),
      ),
      Paint()..color = color,
    );

    final file = xOf(fileLufs);
    final target = xOf(targetLufs);
    final after = afterLufs;
    bar(
      _dotRadius,
      size.width - _dotRadius,
      _trackHeight,
      colors.outlineVariant.withValues(alpha: _trackOpacity),
    );
    if (after != null) {
      bar(file, xOf(after), _trackHeight, colors.primary);
      if (!SongLoudnessWording.isNone(after - targetLufs)) {
        final end = math.max(xOf(after), target);
        for (var x = math.min(xOf(after), target); x < end; x += 2 * _dash) {
          canvas.drawRect(
            Rect.fromLTRB(
              x,
              middle - _dashHeight / 2,
              math.min(x + _dash, end),
              middle + _dashHeight / 2,
            ),
            Paint()..color = colors.primary.withValues(alpha: _dashOpacity),
          );
        }
      }
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(target, middle), width: _targetWidth, height: size.height),
        const Radius.circular(_targetWidth / 2),
      ),
      Paint()..color = colors.onSurface,
    );
    canvas
      ..drawCircle(Offset(file, middle), _dotRadius, Paint()..color = colors.onSurfaceVariant)
      ..drawCircle(Offset(file, middle), _dotRadius - _ringWidth, Paint()..color = colors.surface);
    if (after != null) {
      canvas
        ..drawCircle(
          Offset(xOf(after), middle),
          _dotRadius + _haloWidth,
          Paint()..color = colors.surface,
        )
        ..drawCircle(Offset(xOf(after), middle), _dotRadius, Paint()..color = colors.primary);
    }
  }

  @override
  bool shouldRepaint(_ScalePainter old) =>
      old.fileLufs != fileLufs ||
      old.afterLufs != afterLufs ||
      old.targetLufs != targetLufs ||
      old.colors != colors ||
      old.isRtl != isRtl;
}

enum _KeyMark { file, after, target }

class _KeyItem extends StatelessWidget {
  const _KeyItem({required this.mark, required this.label});

  final _KeyMark mark;
  final String label;

  static const double _dotSize = 10;
  static const double _targetHeight = 12;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        switch (mark) {
          _KeyMark.target => Container(
            width: _targetWidth,
            height: _targetHeight,
            decoration: BoxDecoration(
              color: colors.onSurface,
              borderRadius: BorderRadius.circular(_targetWidth / 2),
            ),
          ),
          _ => Container(
            width: _dotSize,
            height: _dotSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: mark == _KeyMark.after ? colors.primary : null,
              border: mark == _KeyMark.file
                  ? Border.all(color: colors.onSurfaceVariant, width: _ringWidth)
                  : null,
            ),
          ),
        },
        const SizedBox(width: _gap),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
