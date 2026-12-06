import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';

import 'styles_sort.dart';

/// Glyphs AppIcons does not have yet (Material Symbols Rounded codepoints).
const IconData _trendingDown = IconData(0xe8e3, fontFamily: AppIcons.fontFamily); // trending_down
const IconData _category = IconData(0xe574, fontFamily: AppIcons.fontFamily); // category

/// The order's name, hint and icon as the Sort styles sheet and the Sort button show them.
extension StylesSortWords on StylesSort {
  String label(AppLocalizations l10n) => switch (this) {
    StylesSort.mostSongs => l10n.stylesSortMost,
    StylesSort.fewestSongs => l10n.stylesSortFewest,
    StylesSort.aToZ => l10n.stylesSortAToZ,
    StylesSort.byFamily => l10n.stylesSortFamily,
  };

  String hint(AppLocalizations l10n) => switch (this) {
    StylesSort.mostSongs => l10n.stylesSortMostHint,
    StylesSort.fewestSongs => l10n.stylesSortFewestHint,
    StylesSort.aToZ => l10n.stylesSortAToZHint,
    StylesSort.byFamily => l10n.stylesSortFamilyHint,
  };

  IconData get icon => switch (this) {
    StylesSort.mostSongs => _trendingDown,
    StylesSort.fewestSongs => AppIcons.trendingUp,
    StylesSort.aToZ => AppIcons.sortByAlpha,
    StylesSort.byFamily => _category,
  };
}

Future<void> showStylesSortSheet(BuildContext context) =>
    showAppBottomSheet<void>(context: context, builder: (_) => const StylesSortSheet());

/// "Sort styles" (design tonal-styles.js `openSort`): four orders for More styles. Picking one
/// saves it and closes the sheet.
class StylesSortSheet extends ConsumerWidget {
  const StylesSortSheet({super.key});

  static const double _rowMinHeight = 64;
  static const EdgeInsetsDirectional _rowPadding = EdgeInsetsDirectional.fromSTEB(16, 10, 14, 10);
  static const double _gap = 16;
  static const double _dividerOpacity = 0.55;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final picked = ref.watch(stylesSortProvider);
    final line = colors.outline.withValues(alpha: _dividerOpacity);
    return BottomSheetFrame(
      title: l10n.stylesSortTitle,
      subtitle: l10n.stylesSortSubtitle,
      child: RadioGroup<StylesSort>(
        groupValue: picked,
        onChanged: (sort) {
          if (sort == null) return;
          ref.read(stylesSortProvider.notifier).pick(sort);
          Navigator.of(context).pop();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
          child: Material(
            color: colors.surfaceContainer,
            borderRadius: AppRadii.cardRadius,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final sort in StylesSort.values) ...[
                  if (sort.index > 0) Divider(height: 1, thickness: 1, color: line),
                  RadioListTile<StylesSort>(
                    value: sort,
                    controlAffinity: ListTileControlAffinity.trailing,
                    contentPadding: _rowPadding,
                    minTileHeight: _rowMinHeight,
                    horizontalTitleGap: _gap,
                    visualDensity: const VisualDensity(
                      horizontal: VisualDensity.minimumDensity,
                      vertical: VisualDensity.minimumDensity,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    secondary: Icon(
                      sort.icon,
                      color: sort == picked ? colors.primary : colors.onSurfaceVariant,
                    ),
                    title: Text(sort.label(l10n), style: context.appText.rowTitle),
                    subtitle: Text(sort.hint(l10n), style: context.appText.rowSubtitle),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
