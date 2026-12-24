import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/song_file/song_file_seam.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/pill_button.dart';
import 'tile_ground.dart';

/// "Saving “Name.mp3”" in EQ & FX, in place of the row "Save as a song file" while a new song file
/// is made (design tonal-bounce, `.bn-job`).
class SongFileJobLine extends StatelessWidget {
  const SongFileJobLine({super.key, required this.job, required this.onCancel});

  final SongFileJob job;
  final VoidCallback onCancel;

  static const int _wholePercent = 100;

  /// The screen reader says the percent by itself only this often.
  static const int _spokenStep = 25;
  static const double _barHeight = 6;
  static const double _barGap = 6;
  static const double _barTrackOpacity = 0.18;

  /// From here on Cancel has a line of its own, so the name keeps its room.
  static const double _largeTextFrom = 1.3;
  static const EdgeInsets _margin = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    0,
    AppSpacing.listSide,
    AppSpacing.md,
  );
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(16, 10, 8, 10);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isLargeText = MediaQuery.textScalerOf(context).scale(1) > _largeTextFrom;
    final cancel = PillButton(
      label: l10n.songFileCancel,
      style: PillButtonStyle.outline,
      isSmall: true,
      onPressed: onCancel,
    );
    final line = Row(
      children: [
        Icon(AppIcons.audioFile, color: context.colors.primary),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: _progress(context, l10n)),
        if (!isLargeText) ...[const SizedBox(width: AppSpacing.md), cancel],
      ],
    );
    return Padding(
      padding: _margin,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: TileGround.emptyColor(context),
          borderRadius: AppRadii.cardRadius,
        ),
        child: Padding(
          padding: _padding,
          child: isLargeText
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: AppSpacing.sm,
                  children: [line, cancel],
                )
              : line,
        ),
      ),
    );
  }

  Widget _progress(BuildContext context, AppLocalizations l10n) {
    final colors = context.colors;
    final text = context.appText;
    final percent = job.percent?.clamp(0, _wholePercent);
    final title = l10n.songFileJobTitle(job.fileName);
    return Semantics(
      container: true,
      liveRegion: true,
      label: title,
      value: percent == null ? null : l10n.songFilePercent(percent - percent % _spokenStep),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: text.rowTitle.copyWith(color: colors.onSurface, fontWeight: FontWeight.w600),
            ),
            Text(
              percent == null ? l10n.songFileJobNote : l10n.songFileJobPercent(percent),
              style: text.rowSubtitle.copyWith(
                color: colors.onSurfaceVariant,
                fontFeatures: AppFonts.tabularFigures,
              ),
            ),
            const SizedBox(height: _barGap),
            LinearProgressIndicator(
              value: percent == null ? null : percent / _wholePercent,
              minHeight: _barHeight,
              borderRadius: BorderRadius.circular(_barHeight / 2),
              backgroundColor: colors.primary.withValues(alpha: _barTrackOpacity),
            ),
          ],
        ),
      ),
    );
  }
}
