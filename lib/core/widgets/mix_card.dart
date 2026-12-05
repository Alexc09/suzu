import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';
import 'song_cover.dart';

/// The mood word on a sound mix (spec §0 "Energy"). Steady mixes show no badge: the design only
/// draws Calm and Energetic.
enum MixMood { calm, steady, energetic }

/// A sound mix on the All sound mixes page (spec §2 "Mix card", tonal-mixes.css `.smx-card`).
class MixCard extends StatelessWidget {
  const MixCard({
    super.key,
    required this.title,
    required this.songCount,
    required this.singingCount,
    required this.covers,
    this.mood = MixMood.steady,
    this.isOnHome = false,
    this.guess,
    this.onTap,
  });

  final String title;
  final int songCount;
  final int singingCount;

  /// Up to 3 example covers, fanned out. The first is drawn on top.
  final List<CoverArt> covers;
  final MixMood mood;
  final bool isOnHome;

  /// The italic guess line, already worded ("Sounds like J-pop, Trance · mostly Japanese").
  final String? guess;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final badges = [
      if (mood == MixMood.calm) _Badge(icon: AppIcons.spa, label: l10n.mixMoodCalm, isFilled: true),
      if (mood == MixMood.energetic)
        _Badge(icon: AppIcons.bolt, label: l10n.mixMoodEnergetic, isFilled: true),
      if (isOnHome) _Badge(icon: AppIcons.home, label: l10n.mixOnHome, isFilled: false),
    ];

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
        child: Pressable(
          onTap: onTap,
          borderRadius: AppRadii.cardRadius,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 8, 12),
            child: Row(
              children: [
                _CoverFan(covers: covers, ringColor: colors.surfaceContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badges.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Wrap(spacing: 6, runSpacing: 6, children: badges),
                        ),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(color: colors.onSurface),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.mixMeta(songCount, singingCount),
                        style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      if (guess != null) ...[
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(AppIcons.autoAwesome, size: 14, fill: 1, color: colors.primary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                guess!,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(AppIcons.chevronRight, size: 22, color: colors.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.label, required this.isFilled});

  final IconData icon;
  final String label;
  final bool isFilled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final foreground = isFilled ? colors.onSecondaryContainer : colors.primary;
    return Container(
      constraints: const BoxConstraints(minHeight: 24),
      padding: const EdgeInsetsDirectional.fromSTEB(7, 2, 10, 2),
      decoration: BoxDecoration(
        color: isFilled ? colors.secondaryContainer : null,
        border: isFilled ? null : Border.all(color: colors.outlineVariant),
        borderRadius: AppRadii.chipRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: foreground, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Three example covers: the first in front, the other two rotated ±6° at 88% behind it.
class _CoverFan extends StatelessWidget {
  const _CoverFan({required this.covers, required this.ringColor});

  final List<CoverArt> covers;
  final Color ringColor;

  static const double _width = 76;
  static const double _height = 64;
  static const double _coverSize = 52;
  static const double _ring = 2;
  static const double _sideScale = 0.88;
  static const double _sideOpacity = 0.9;
  static const double _sideTurnRadians = 6 * math.pi / 180;

  /// One cover in front, one turned to each side.
  static const int _shownCoverCount = 3;

  Widget _cover(CoverArt art) => Container(
    padding: const EdgeInsets.all(_ring),
    decoration: BoxDecoration(
      color: ringColor,
      borderRadius: BorderRadius.circular(AppRadii.cover + _ring),
    ),
    child: SongCover(art: art, size: _coverSize - _ring * 2, radius: AppRadii.cover),
  );

  Widget _side(CoverArt art, double turn) => Opacity(
    opacity: _sideOpacity,
    child: Transform.rotate(
      angle: turn,
      child: Transform.scale(scale: _sideScale, child: _cover(art)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final shown = covers.take(_shownCoverCount).toList();
    return ExcludeSemantics(
      child: SizedBox(
        width: _width,
        height: _height,
        child: Stack(
          children: [
            if (shown.length > 1)
              Positioned(left: 0, top: 6, child: _side(shown[1], -_sideTurnRadians)),
            if (shown.length > 2)
              Positioned(left: 24, top: 6, child: _side(shown[2], _sideTurnRadians)),
            if (shown.isNotEmpty) Positioned(left: 12, top: 6, child: _cover(shown[0])),
          ],
        ),
      ),
    );
  }
}
