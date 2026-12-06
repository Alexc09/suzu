import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';

import 'tag_fix_icons.dart';

/// Icon → text in a choice row (design `.sty-opt` gap 14).
const double _choiceIconGap = 14;

/// Choice rows: 10 above and below (design `.srow`).
const double _choiceVerticalPadding = 10;

/// Title → subtitle (design `.srow-main small` margin-top 2).
const double _subtitleGap = 2;

/// Rows on a `surface` block inside the sheet, with full-width lines between
/// them (design `.sgroup.sty-optlist`, `.srow + .srow`).
class ChoiceGroup extends StatelessWidget {
  const ChoiceGroup({super.key, required this.children, this.bottom = AppSpacing.sm});

  final List<Widget> children;

  /// Space below the group: 8 for option lists (`.sty-optlist`), 16 for
  /// other groups (`.sgroup`).
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, bottom),
      child: Material(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: colors.outlineVariant),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// One pickable answer: a radio circle (or [icon]), a title and an optional
/// muted line. Announced as a selectable radio button.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  /// Shown instead of the radio circle ("block" for "None of these").
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final leading =
        icon ?? (isSelected ? TagFixIcons.radioButtonChecked : TagFixIcons.radioButtonUnchecked);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight - AppSpacing.lg),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: _choiceVerticalPadding,
            ),
            child: Row(
              children: [
                Icon(
                  leading,
                  fill: isSelected ? 1 : 0,
                  color: isSelected ? colors.primary : colors.onSurfaceVariant,
                ),
                const SizedBox(width: _choiceIconGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Design `.srow-main b` 15/20 w500; w650 when picked.
                      Text(
                        title,
                        style: textTheme.bodyLarge?.copyWith(
                          color: colors.onSurface,
                          fontWeight: isSelected ? AppFontWeights.semiBoldPlus : FontWeight.w500,
                        ),
                      ),
                      if (subtitle != null) const SizedBox(height: _subtitleGap),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A muted note with an icon ("Your fix stays in this app …"): design
/// `.why`, margin [top] 24 4, icon 18 centred, gap 10.
class SheetNote extends StatelessWidget {
  const SheetNote({super.key, required this.icon, required this.text, this.top = AppSpacing.md});

  final IconData icon;
  final String text;

  /// Space above the note: 12, or 4 after an option list (`.sty-quiet`).
  final double top;

  static const double _iconSize = 18;
  static const double _iconGap = 10;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.xl, top, AppSpacing.xl, AppSpacing.xs),
      child: Row(
        children: [
          Icon(icon, size: _iconSize, color: color),
          const SizedBox(width: _iconGap),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// A small heading in `primary` ("Pick the right answer"), announced as a
/// header: design `.sgroup-h`, padding 16 20 8, 13 w650 with line height 1.
class SheetGroupLabel extends StatelessWidget {
  const SheetGroupLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      AppSpacing.lg,
      AppSpacing.textSide,
      AppSpacing.sm,
    ),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.appText.groupLabel.copyWith(color: context.colors.primary, height: 1),
      ),
    ),
  );
}
