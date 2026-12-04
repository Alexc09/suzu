import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';

/// The 64 dp page bar of a pushed page that is not a tab (spec §2 "Page bar"): back, a one-line
/// title and optional [actions]. Use it as a `Scaffold.appBar`.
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
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    titleTextStyle: context.appText.pageBarTitle.copyWith(color: context.colors.onSurface),
    actions: actions,
  );
}
