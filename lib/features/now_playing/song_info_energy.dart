import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/whole_words.dart';
import 'song_info_parts.dart';
import 'song_tags.dart';
import 'song_tags_wording.dart';

/// Spec §2 "Energy scale": a gradient track with a ringed dot, ends "Calm" and "Energetic".
class SongInfoEnergy extends StatelessWidget {
  const SongInfoEnergy({super.key, required this.tags});

  final SongTags tags;

  static const double _trackHeight = 8;
  static const double _dotSize = 18;
  static const double _minPosition = 0.03;
  static const double _maxPosition = 0.97;

  /// Track → "Calm / Energetic" (design `.energy-ends` margin-top 6).
  static const double _endsGap = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final position = tags.energyPosition.clamp(_minPosition, _maxPosition);
    return Semantics(
      label: l10n.nowPlayingEnergyLabel,
      value: tags.energyValue(l10n),
      excludeSemantics: true,
      child: Padding(
        padding: songInfoRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.bolt, size: songInfoRowIconSize, color: colors.onSurfaceVariant),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.nowPlayingEnergyLabel, style: songInfoLabelStyle(context)),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    height: _dotSize,
                    child: LayoutBuilder(
                      builder: (context, constraints) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Container(
                            height: _trackHeight,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(_trackHeight),
                              gradient: LinearGradient(
                                colors: [colors.secondaryContainer, colors.primary],
                              ),
                            ),
                          ),
                          PositionedDirectional(
                            start: constraints.maxWidth * position - _dotSize / 2,
                            child: Container(
                              width: _dotSize,
                              height: _dotSize,
                              decoration: BoxDecoration(
                                color: colors.surface,
                                shape: BoxShape.circle,
                                border: Border.all(color: colors.primary, width: 4),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: _endsGap),
                  // Both get smaller together when they need more than the line.
                  WholeWords.oneLine(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      spacing: AppSpacing.sm,
                      children: [
                        Text(
                          l10n.nowPlayingEnergyCalm,
                          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        Text(
                          l10n.nowPlayingEnergyEnergetic,
                          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
