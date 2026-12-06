import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';

/// What a playlist row's round tick says: all the songs are in, some are, or none.
enum AddToPlaylistTick { none, some, all }

/// One row of an Add to playlist sheet's [SheetListCard] (design `.srow`): min 64 high, padding 10 16, a 24 icon, 16 gap,
/// the name over a muted line, and a round tick at the end ([tick] null: no tick, as on New
/// playlist). Screen readers hear a ticked row as a checked checkbox, and "some in" as mixed.
class AddToPlaylistRow extends StatelessWidget {
  const AddToPlaylistRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.tick,
    this.isIconPrimary = false,
  });

  final IconData icon;

  /// Favourites' heart is filled and in `primary`; other icons are muted.
  final bool isIconPrimary;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final AddToPlaylistTick? tick;

  static const double _minHeight = 64;
  static const double _verticalPadding = 10;

  /// `.srow-main small { margin-top: 2px }`.
  static const double _subtitleGap = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tick = this.tick;
    final isAllIn = tick == AddToPlaylistTick.all;
    return MergeSemantics(
      child: Semantics(
        checked: tick == null ? null : isAllIn,
        mixed: tick == AddToPlaylistTick.some ? true : null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: _verticalPadding,
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    fill: isIconPrimary ? 1 : 0,
                    color: isIconPrimary ? colors.primary : colors.onSurfaceVariant,
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                        ),
                        const SizedBox(height: _subtitleGap),
                        Text(
                          subtitle,
                          style: context.appText.rowSubtitle.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (tick != null) ...[
                    const SizedBox(width: AppSpacing.lg),
                    Icon(
                      isAllIn ? AppIcons.checkCircle : AppIcons.radioButtonUnchecked,
                      fill: isAllIn ? 1 : 0,
                      color: isAllIn ? colors.primary : colors.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The muted tip under the card, with an info icon (design `.why.pl-tip`: margin 12 24 4,
/// icon 18, gap 10, 13/18).
class AddToPlaylistTip extends StatelessWidget {
  const AddToPlaylistTip(this.text, {super.key});

  final String text;

  static const double _iconSize = 18;
  static const double _iconGap = 10;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(AppIcons.info, size: _iconSize, color: muted),
          const SizedBox(width: _iconGap),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: muted)),
          ),
        ],
      ),
    );
  }
}
