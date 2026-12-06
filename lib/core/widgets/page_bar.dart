import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// The 64 dp page bar of a pushed page that is not a tab (spec §2 "Page bar"): back, a one-line
/// title and optional [actions]. Use it as a `Scaffold.appBar`.
///
/// Design `.opage-bar`: 4 side padding and a 4 gap between items, so the title starts at 56
/// (4 + 48 back button + 4) and the actions sit 4 apart, 4 from the end.
class PageBar extends StatelessWidget implements PreferredSizeWidget {
  const PageBar({super.key, required this.title, this.actions = const []});

  final String title;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(AppSizes.topBarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    toolbarHeight: AppSizes.topBarHeight,
    backgroundColor: context.colors.surface,
    surfaceTintColor: Colors.transparent,
    leading: IconButton(
      onPressed: () => Navigator.of(context).maybePop(),
      tooltip: AppLocalizations.of(context).back,
      icon: const Icon(AppIcons.arrowBack),
    ),
    // The leading slot is 56 wide (4 + 48 + 4), so no further spacing before the title.
    titleSpacing: 0,
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    titleTextStyle: context.appText.pageBarTitle.copyWith(color: context.colors.onSurface),
    actionsPadding: const EdgeInsetsDirectional.only(end: AppSizes.topBarSidePadding),
    actions: [
      for (final (index, action) in actions.indexed) ...[
        if (index > 0) const SizedBox(width: AppSizes.topBarItemGap),
        action,
      ],
    ],
  );
}
