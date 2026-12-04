import 'package:flutter/material.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/l10n/app_localizations.dart';

/// The 64 dp page bar of the mix pages (spec §2 "Page bar"): back and a title.
PreferredSizeWidget mixPageBar(BuildContext context, String title) => AppBar(
  toolbarHeight: AppSizes.topBarHeight,
  backgroundColor: context.colors.surface,
  surfaceTintColor: Colors.transparent,
  leading: IconButton(
    onPressed: () => Navigator.of(context).maybePop(),
    tooltip: AppLocalizations.of(context).back,
    icon: const Icon(AppIcons.arrowBack),
  ),
  title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
  titleTextStyle: context.appText.pageBarTitle.copyWith(
    color: context.colors.onSurface,
  ),
);
