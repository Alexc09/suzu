import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';

/// Sizes of the Songs tab's active-filter chips (design
/// tonal-sort.css `.srt-btn`, `.flt-n`, `.flt-chip`, `.flt-clear`). Each keeps a 48 dp tap area
/// around its smaller visible shape, as the design's `::after` does.
abstract final class SongsToolbarSizes {
  static const double chipHeight = AppSizes.chipHeight;
  static const double chipIcon = 16;
  static const double chipGap = AppSpacing.xs;
  static const EdgeInsetsDirectional chipPadding = EdgeInsetsDirectional.only(start: 12, end: 8);
  static const double clearAllSidePadding = 10;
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
