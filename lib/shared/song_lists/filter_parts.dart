import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/min_touch_target.dart';

/// Filter sheet sizes from the design (tonal-sort.css `.flt-*` and `.srt-oh`, tonal-app.css
/// `.chip` and `.why`).
abstract final class FilterSizes {
  /// Side margin of the chips, the search boxes, the notes, the stars and the tempo block.
  static const double side = AppSpacing.textSide;
  static const double chipsBottom = 6;

  /// Under the rating and the tempo.
  static const double blockBottom = 4;

  /// The line that says the tempo, and the one under the stars.
  static const double lineTextSize = 15;
}

/// A group's name ("Style").
class SheetGroupLabel extends StatelessWidget {
  const SheetGroupLabel(this.text, {super.key, this.bottom = AppSpacing.sm});
  final String text;
  final double bottom;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, bottom),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.appText.groupLabel.copyWith(color: context.colors.primary, height: 1),
      ),
    ),
  );
}

/// The line about running analysis above the groups, and what a group can match above its chips (design
/// `.why`, `.flt-prog-note`).
class FilterInfoNote extends StatelessWidget {
  const FilterInfoNote({super.key, required this.text});
  final String text;

  static const double _iconSize = 18;
  static const double _iconGap = 10;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.sm),
      child: Row(
        children: [
          Icon(AppIcons.info, size: _iconSize, color: color),
          const SizedBox(width: _iconGap),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// A small note among or in place of a group's chips (design `.flt-note`).
class FilterNote extends StatelessWidget {
  const FilterNote({super.key, required this.text});
  final String text;

  static const double _top = 2;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _top),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(height: 16 / 12, color: context.colors.onSurfaceVariant),
    ),
  );
}

/// A group's chips, 8 apart, then an optional [note].
class FilterChipWrap extends StatelessWidget {
  const FilterChipWrap({super.key, required this.children, this.note});
  final List<Widget> children;
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      FilterSizes.side,
      0,
      FilterSizes.side,
      FilterSizes.chipsBottom,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        if (children.isNotEmpty)
          Wrap(spacing: AppSpacing.sm, runSpacing: AppSpacing.sm, children: children),
        if (note case final note?) FilterNote(text: note),
      ],
    ),
  );
}

/// A filter chip with its live count; disabled at 0 unless it is on.
class FilterCountChip extends StatelessWidget {
  const FilterCountChip({
    super.key,
    required this.label,
    this.spokenLabel,
    required this.count,
    required this.mostCount,
    required this.isSelected,
    required this.onTap,
  });

  final String label;

  /// For the screen reader, in place of [label].
  final String? spokenLabel;
  final int count;

  /// The count with nothing picked in the sheet: no pick makes it higher. The chip keeps room for it,
  /// so that picks elsewhere, which make [count] lower, never move the chips after it.
  final int mostCount;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SteadyFilterChip(
    label: label,
    spokenLabel: spokenLabel,
    smallText: '$count',
    widestSmallText: '${max(count, mostCount)}',
    isSelected: isSelected,
    onSelected: isSelected || count > 0 ? onTap : null,
  );
}

/// A filter chip that keeps its width when picked (review R3-B03): a pick shows only as the
/// chip's fill, with no tick, so picking a chip never moves the chips after it. (A tick space
/// kept on every chip left a blank gap on the left of each unpicked chip.) It is 32 high and
/// takes touches 8 further up and down (the sheet has the [MinTouchTargetArea]).
class SteadyFilterChip extends StatelessWidget {
  const SteadyFilterChip({
    super.key,
    required this.label,
    this.spokenLabel,
    this.smallText,
    this.widestSmallText,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;

  /// For the screen reader, in place of [label].
  final String? spokenLabel;

  /// The count or tempo range after the name, smaller and muted: "K-pop 84", "Slow under 90".
  final String? smallText;

  /// The chip keeps room for this in place of [smallText]. Null: only for [smallText].
  final String? widestSmallText;
  final bool isSelected;

  /// Null shows the chip turned off.
  final VoidCallback? onSelected;

  /// The design's 14 dp sides: Flutter adds 8 dp around the label.
  static const double _sidePadding = 6;

  /// 2 dp less high: Flutter draws the outline around the 32 dp, the design inside them.
  static const VisualDensity _outlineInside = VisualDensity(vertical: -1);

  /// The design's 6 dp gap plus 2 dp margin.
  static const double _smallTextGap = AppSpacing.sm;
  static const double _disabledOpacity = 0.45;
  static const double _pickedSmallTextOpacity = 0.8;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final textColor = isSelected ? colors.onSecondaryContainer : colors.onSurface;
    final smallStyle = textTheme.bodySmall?.copyWith(
      color: isSelected
          ? colors.onSecondaryContainer.withValues(alpha: _pickedSmallTextOpacity)
          : colors.onSurfaceVariant,
      fontFeatures: AppFonts.tabularFigures,
    );
    final chip = FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(label, semanticsLabel: spokenLabel)),
          if (smallText case final smallText?) ...[
            const SizedBox(width: _smallTextGap),
            Stack(
              children: [
                if (widestSmallText case final widest? when widest != smallText)
                  Visibility(
                    visible: false,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: Text(widest, style: smallStyle),
                  ),
                Text(smallText, style: smallStyle),
              ],
            ),
          ],
        ],
      ),
      labelStyle: textTheme.bodyMedium?.copyWith(color: textColor),
      padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
      visualDensity: _outlineInside,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      selected: isSelected,
      showCheckmark: false,
      onSelected: onSelected == null ? null : (_) => onSelected!(),
    );
    return MinTouchTarget(
      child: onSelected == null ? Opacity(opacity: _disabledOpacity, child: chip) : chip,
    );
  }
}

/// "Any rating" and "Any tempo" at the end of their line (design `.flt-link`).
class FilterLink extends StatelessWidget {
  const FilterLink({super.key, required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;

  static const double _sidePadding = 4;
  static const double _minHeight = 32;

  @override
  Widget build(BuildContext context) => MinTouchTarget(
    child: TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(0, _minHeight),
        padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: context.appText.tagChip.copyWith(fontWeight: FontWeight.w600),
      ),
      onPressed: onPressed,
      child: Text(label),
    ),
  );
}

/// "Find a style" and "Title or artist" (design `.flt-search`).
class FilterSearchBox extends StatelessWidget {
  const FilterSearchBox({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    this.semanticLabel,
  });

  final TextEditingController controller;
  final String hint;

  /// What a screen reader calls the box; null: [hint].
  final String? semanticLabel;
  final ValueChanged<String> onChanged;

  static const double _height = 44;
  static const double _sidePadding = 14;
  static const double _icon = 20;
  static const double _bottom = 10;
  static const double _textSize = 15;
  static const double _focusRing = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyle = Theme.of(context).textTheme.bodyLarge!.copyWith(fontSize: _textSize);
    return Padding(
      padding: const EdgeInsets.fromLTRB(FilterSizes.side, 0, FilterSizes.side, _bottom),
      // One node named by the hint: the bar's own tap area has no label (R1-D01 made it
      // show when the sheet grows with the screen).
      child: MergeSemantics(
        child: Semantics(
          label: semanticLabel,
          child: SearchBar(
            controller: controller,
            hintText: hint,
            leading: Icon(AppIcons.search, size: _icon, color: colors.onSurfaceVariant),
            elevation: const WidgetStatePropertyAll(0),
            backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerHigh),
            textStyle: WidgetStatePropertyAll(textStyle.copyWith(color: colors.onSurface)),
            hintStyle: WidgetStatePropertyAll(textStyle.copyWith(color: colors.onSurfaceVariant)),
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: colors.primary, width: _focusRing)
                  : BorderSide.none,
            ),
            padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: _sidePadding)),
            constraints: const BoxConstraints(minHeight: _height, maxHeight: _height),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }
}
