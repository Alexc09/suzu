import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import 'stats_listening_cards.dart';
import 'stats_view_model.dart';

/// Your stats (spec: Stats, a small personal "Wrapped" with real numbers only). For now only
/// its Listening section; the Your library cards come later.
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final listening = ref.watch(statsListeningProvider);
    return TabPageScaffold(
      title: l10n.pageStats,
      buttons: TopBarButtons.settingsOnly,
      slivers: [
        SliverToBoxAdapter(child: LargePageTitle(l10n.pageStats)),
        SliverToBoxAdapter(child: _SectionHeading(l10n.statsListening)),
        // `value` stays while a new play reloads the numbers, so the page does not flash.
        ...switch ((listening.value, listening.hasError)) {
          (final value?, _) when value.isEmpty => [
            const SliverToBoxAdapter(child: _ListeningEmptyCard()),
          ],
          (final value?, _) => [
            SliverToBoxAdapter(child: ListeningTimeCard(listening: value)),
            SliverToBoxAdapter(
              child: MostPlayedSongsCard(songs: value.mostPlayed),
            ),
            if (value.topArtists.isNotEmpty)
              SliverToBoxAdapter(
                child: TopArtistsCard(artists: value.topArtists),
              ),
          ],
          (null, true) => [
            SliverToBoxAdapter(
              child: EmptyState(
                icon: AppIcons.errorIcon,
                title: l10n.statsLoadError,
                actions: [
                  PillButton(
                    label: l10n.homeTryAgain,
                    icon: AppIcons.refresh,
                    style: PillButtonStyle.tonal,
                    onPressed: () => ref.invalidate(statsListeningProvider),
                  ),
                ],
              ),
            ),
          ],
          _ => const <Widget>[],
        },
        const SliverToBoxAdapter(
          child: SizedBox(height: AppSizes.scrollEndGap),
        ),
      ],
    );
  }
}

/// `.st-section`: 16 above, 10 below, text side padding.
class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      16,
      AppSpacing.textSide,
      10,
    ),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: context.appText.statsSection.copyWith(
          color: context.colors.onSurface,
        ),
      ),
    ),
  );
}

class _ListeningEmptyCard extends StatelessWidget {
  const _ListeningEmptyCard();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatsCard(
      padding: EdgeInsets.zero,
      child: Center(
        child: EmptyState(
          icon: AppIcons.headphones,
          title: l10n.statsListeningEmptyTitle,
          message: l10n.statsListeningEmptyText,
        ),
      ),
    );
  }
}
