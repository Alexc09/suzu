import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import 'search_blocks.dart';

/// The room around and between the filter buttons (design tonal-chrome-search.css).
@immutable
class SearchFilterSpacing {
  const SearchFilterSpacing({
    required this.between,
    required this.start,
    required this.end,
    required this.inside,
  });

  static const SearchFilterSpacing normal = SearchFilterSpacing(
    between: 8,
    start: 16,
    end: 8,
    inside: 4,
  );

  /// The other spacings, in the order they are tried (`.sf-snug`, `.sf-tight`, `.sf-wide`).
  static const List<SearchFilterSpacing> others = [
    SearchFilterSpacing(between: 6, start: 13, end: 6, inside: 4),
    SearchFilterSpacing(between: 6, start: 11, end: 5, inside: 2),
    SearchFilterSpacing(between: 8, start: 20, end: 12, inside: 4),
  ];

  /// Between two buttons.
  final double between;

  /// Before the button's word, and after its arrow.
  final double start;
  final double end;

  /// Between the word, the count and the arrow.
  final double inside;
}

/// The width of a button's words without any spacing: its name, and its count when some are on.
typedef SearchFilterWords = ({double name, double? count});

/// How much of the last button must show, and how much of it must be hidden.
const double _peek = 14;
const double _arrowSize = 20;

/// The count's smallest width, and its extra room on the left.
const double _countMinWidth = 18;
const double _countStart = 2;

double _buttonWidth(SearchFilterWords words, SearchFilterSpacing spacing) {
  final count = words.count;
  final countWidth = count == null
      ? 0.0
      : spacing.inside + _countStart + (count < _countMinWidth ? _countMinWidth : count);
  return spacing.start + words.name + countWidth + spacing.inside + _arrowSize + spacing.end;
}

/// The spacing that leaves one button cut off by the edge of a row [rowWidth] wide, so people see
/// the row scrolls (design `cutLast`). The normal one when none does, as on a wide screen where
/// every button fits.
SearchFilterSpacing searchFilterSpacing(List<SearchFilterWords> buttons, double rowWidth) {
  for (final spacing in [SearchFilterSpacing.normal, ...SearchFilterSpacing.others]) {
    var left = AppSpacing.listSide;
    for (final button in buttons) {
      final right = left + _buttonWidth(button, spacing);
      if (left < rowWidth - _peek && right > rowWidth + _peek) return spacing;
      left = right + spacing.between;
    }
  }
  return SearchFilterSpacing.normal;
}

/// Under the search box (design tonal-chrome-search.js): Voice, Style, Language, Mood and
/// Instruments. Each opens its own list and shows how many of its labels are on.
class SearchFilterRow extends StatelessWidget {
  const SearchFilterRow({super.key, required this.blocks, required this.onOpen});

  final List<SearchBlock> blocks;
  final ValueChanged<SearchBlockKind> onOpen;

  static const double _buttonHeight = 44;

  /// The touch area reaches into the 8 above and the 4 below the buttons.
  static const double _touchOverhang = (AppSizes.minTouchTarget - _buttonHeight) / 2;

  static double _widthOf(BuildContext context, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nameStyle = context.appText.filterChip;
    final counts = [
      for (final kind in SearchBlockKind.values) blocks.where((b) => b.key.kind == kind).length,
    ];
    final words = [
      for (final (i, kind) in SearchBlockKind.values.indexed)
        (
          name: _widthOf(
            context,
            l10n.searchFilterName(kind.name),
            counts[i] > 0 ? _onStyle(nameStyle) : nameStyle,
          ),
          count: counts[i] > 0 ? _widthOf(context, '${counts[i]}', _countStyle(nameStyle)) : null,
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = searchFilterSpacing(words, constraints.maxWidth);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            AppSpacing.sm - _touchOverhang,
            AppSpacing.listSide,
            AppSpacing.xs - _touchOverhang,
          ),
          child: Row(
            spacing: spacing.between,
            children: [
              for (final (i, kind) in SearchBlockKind.values.indexed)
                _FilterButton(
                  name: l10n.searchFilterName(kind.name),
                  count: counts[i],
                  spacing: spacing,
                  onTap: () => onOpen(kind),
                ),
            ],
          ),
        );
      },
    );
  }

  static TextStyle _onStyle(TextStyle name) =>
      name.copyWith(fontWeight: AppFontWeights.semiBoldPlus);

  static TextStyle _countStyle(TextStyle name) =>
      name.copyWith(fontWeight: FontWeight.w700, fontFeatures: AppFonts.tabularFigures);
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({
    required this.name,
    required this.count,
    required this.spacing,
    required this.onTap,
  });

  final String name;
  final int count;
  final SearchFilterSpacing spacing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOn = count > 0;
    final foreground = isOn ? colors.onSecondaryContainer : colors.onSurface;
    final nameStyle = context.appText.filterChip.copyWith(color: foreground);
    return Semantics(
      button: true,
      label: isOn ? AppLocalizations.of(context).searchFilterPicked(name, count) : name,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SearchFilterRow._touchOverhang),
          child: Material(
            color: isOn ? colors.secondaryContainer : colors.surfaceContainerHigh,
            borderRadius: AppRadii.pillRadius,
            child: InkWell(
              onTap: onTap,
              borderRadius: AppRadii.pillRadius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: SearchFilterRow._buttonHeight),
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: spacing.start, end: spacing.end),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: spacing.inside,
                    children: [
                      Text(name, style: isOn ? SearchFilterRow._onStyle(nameStyle) : nameStyle),
                      if (isOn)
                        Container(
                          margin: const EdgeInsetsDirectional.only(start: _countStart),
                          constraints: const BoxConstraints(minWidth: _countMinWidth),
                          child: Text(
                            '$count',
                            textAlign: TextAlign.center,
                            style: SearchFilterRow._countStyle(nameStyle),
                          ),
                        ),
                      Icon(
                        AppIcons.expandMore,
                        size: _arrowSize,
                        color: isOn ? foreground : colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
