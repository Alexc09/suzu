import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';

/// Sizes of the Songs tab's Sort and Filter buttons and its active-filter chips (design
/// tonal-sort.css `.srt-btn`, `.flt-n`, `.flt-chip`, `.flt-clear`). Each keeps a 48 dp tap area
/// around its smaller visible shape, as the design's `::after` does.
abstract final class SongsToolbarSizes {
  static const double buttonHeight = AppSizes.pillButtonSmallHeight;
  static const double buttonIcon = 18;
  static const double caretIcon = 22;
  static const double buttonGap = 6;
  static const EdgeInsetsDirectional buttonPadding = EdgeInsetsDirectional.only(start: 12, end: 8);

  static const double badgeSize = 20;
  static const double badgeSidePadding = 6;

  static const double chipHeight = AppSizes.chipHeight;
  static const double chipIcon = 16;
  static const double chipGap = AppSpacing.xs;
  static const EdgeInsetsDirectional chipPadding = EdgeInsetsDirectional.only(start: 12, end: 8);
  static const double clearAllSidePadding = 10;
}

/// The outlined pill of the Sort and Filter buttons. [isOn] fills it (Filter with picks).
class SongsToolbarButton extends StatelessWidget {
  const SongsToolbarButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isOn = false,
    this.badgeCount,
    this.showsCaret = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isOn;

  /// The number in the primary-coloured badge after the label (Filter's pick count).
  final int? badgeCount;

  /// The ▾ after the label (Sort).
  final bool showsCaret;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textColor = isOn ? colors.onSecondaryContainer : colors.onSurface;
    final iconColor = isOn ? colors.onSecondaryContainer : colors.onSurfaceVariant;
    final shape = StadiumBorder(side: isOn ? BorderSide.none : BorderSide(color: colors.outline));
    final count = badgeCount;
    return SizedBox(
      height: AppSizes.minTouchTarget,
      child: InkWell(
        onTap: onPressed,
        customBorder: shape,
        // widthFactor 1: in the toolbar's Wrap a plain Center would take the whole row width,
        // so Sort and Filter stacked one per line (design review A02).
        child: Center(
          widthFactor: 1,
          child: Material(
            color: isOn ? colors.secondaryContainer : Colors.transparent,
            shape: shape,
            child: Container(
              height: SongsToolbarSizes.buttonHeight,
              padding: SongsToolbarSizes.buttonPadding,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: SongsToolbarSizes.buttonIcon, color: iconColor),
                  const SizedBox(width: SongsToolbarSizes.buttonGap),
                  Text(
                    label,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: textColor),
                  ),
                  if (showsCaret)
                    Icon(
                      AppIcons.arrowDropDown,
                      size: SongsToolbarSizes.caretIcon,
                      color: iconColor,
                    ),
                  if (count != null) ...[
                    const SizedBox(width: SongsToolbarSizes.buttonGap),
                    _CountBadge(count: count),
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

class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      // A fixed height: with its centred text the badge would otherwise fill the button's height.
      height: SongsToolbarSizes.badgeSize,
      constraints: const BoxConstraints(minWidth: SongsToolbarSizes.badgeSize),
      padding: const EdgeInsets.symmetric(horizontal: SongsToolbarSizes.badgeSidePadding),
      alignment: Alignment.center,
      decoration: ShapeDecoration(color: colors.primary, shape: const StadiumBorder()),
      child: Text(
        '$count',
        style: Theme.of(
          context,
        ).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: colors.onPrimary),
      ),
    );
  }
}

/// One filter that is on, under the Sort row: its name and ✕. Tapping anywhere removes it.
class ActiveFilterChip extends StatelessWidget {
  const ActiveFilterChip({
    super.key,
    required this.label,
    required this.removeLabel,
    required this.onRemove,
  });

  final String label;

  /// What a screen reader says: "Remove filter K-pop".
  final String removeLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: removeLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: AppSizes.minTouchTarget,
        child: InkWell(
          onTap: onRemove,
          borderRadius: AppRadii.chipRadius,
          child: Center(
            widthFactor: 1,
            child: Material(
              color: colors.secondaryContainer,
              borderRadius: AppRadii.chipRadius,
              child: Container(
                height: SongsToolbarSizes.chipHeight,
                padding: SongsToolbarSizes.chipPadding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: context.appText.tagChip.copyWith(color: colors.onSecondaryContainer),
                    ),
                    const SizedBox(width: SongsToolbarSizes.chipGap),
                    Icon(
                      AppIcons.close,
                      size: SongsToolbarSizes.chipIcon,
                      color: colors.onSecondaryContainer,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Clear all" after the active filters: small primary text, 32 dp visible, 48 dp to tap.
class ClearFiltersButton extends StatelessWidget {
  const ClearFiltersButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: SizedBox(
        height: AppSizes.minTouchTarget,
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: SongsToolbarSizes.clearAllSidePadding),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: context.appText.tagChip.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
