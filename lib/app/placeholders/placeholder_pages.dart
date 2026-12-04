import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/wordmark_slot.dart';
import '../shell/main_tab.dart';

/// Stand-in for a main tab until its feature screen is built. Says which screen comes here.
class TabPlaceholderPage extends StatelessWidget {
  const TabPlaceholderPage({super.key, required this.tab});

  final MainTab tab;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = tab.label(l10n);
    final isHome = tab == MainTab.home;
    return TabPageScaffold(
      title: isHome ? null : name,
      showsWordmark: isHome,
      slivers: [
        SliverToBoxAdapter(
          child: isHome
              ? const Padding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.textSide,
                    4,
                    AppSpacing.textSide,
                    24,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: WordmarkSlot(),
                  ),
                )
              : LargePageTitle(name),
        ),
        SliverToBoxAdapter(
          child: _PlaceholderNote(l10n.placeholderScreen(name)),
        ),
      ],
    );
  }
}

/// Stand-in for a pushed view (Settings, Stats) until its feature screen is built.
class PushedPlaceholderPage extends StatelessWidget {
  const PushedPlaceholderPage({
    super.key,
    required this.title,
    required this.buttons,
  });

  final String title;
  final TopBarButtons buttons;

  @override
  Widget build(BuildContext context) => TabPageScaffold(
    title: title,
    buttons: buttons,
    slivers: [
      SliverToBoxAdapter(child: LargePageTitle(title)),
      SliverToBoxAdapter(
        child: _PlaceholderNote(
          AppLocalizations.of(context).placeholderScreen(title),
        ),
      ),
    ],
  );
}

class _PlaceholderNote extends StatelessWidget {
  const _PlaceholderNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide),
    child: Text(
      message,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}
