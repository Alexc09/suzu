import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/option_rows.dart';

import 'styles_sort.dart';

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
    StylesSort.mostSongs => AppIcons.trendingDown,
    StylesSort.fewestSongs => AppIcons.trendingUp,
    StylesSort.aToZ => AppIcons.sortByAlpha,
    StylesSort.byFamily => AppIcons.category,
  };
}

Future<void> showStylesSortSheet(BuildContext context) =>
    showAppBottomSheet<void>(context: context, builder: (_) => const StylesSortSheet());

/// "Sort styles" (design tonal-styles.js `openSort`): four orders for More styles. Picking one
/// saves it and closes the sheet.
class StylesSortSheet extends ConsumerWidget {
  const StylesSortSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final picked = ref.watch(stylesSortProvider);
    void pick(StylesSort sort) {
      ref.read(stylesSortProvider.notifier).pick(sort);
      Navigator.of(context).pop();
    }

    return BottomSheetFrame(
      title: l10n.stylesSortTitle,
      subtitle: l10n.stylesSortSubtitle,
      child: RadioGroup<StylesSort>(
        groupValue: picked,
        onChanged: (sort) {
          if (sort != null) pick(sort);
        },
        child: OptionList(
          bottom: 0,
          children: [
            for (final sort in StylesSort.values)
              OptionRadioRow<StylesSort>(
                value: sort,
                icon: sort.icon,
                isPicked: sort == picked,
                title: sort.label(l10n),
                subtitle: sort.hint(l10n),
                onPicked: pick,
              ),
          ],
        ),
      ),
    );
  }
}
