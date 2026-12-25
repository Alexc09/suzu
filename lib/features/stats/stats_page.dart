import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/language_name.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import 'stats_card.dart';
import 'stats_library.dart';
import 'stats_library_cards.dart';
import 'stats_listening_row.dart';
import 'stats_view_model.dart';

/// Your stats (real numbers only): Listening, one chart per card (design "Cards", tonal-stats),
/// then Your library (song total; vocals, styles, moods and languages from the AI tags, hidden when
/// AI is off).
class StatsPage extends ConsumerWidget {
  const StatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final listening = ref.watch(statsListeningProvider);
    final library = ref.watch(statsLibraryProvider).value;
    final isAiOn = ref.watch(aiEnabledProvider);
    return TabPageScaffold(
      title: l10n.pageStats,
      hasAppButtons: false,
      slivers: [
        SliverToBoxAdapter(child: LargePageTitle(l10n.pageStats)),
        SliverToBoxAdapter(child: _SectionHeading(l10n.statsListening)),
        // `value` stays while a new play reloads the numbers, so the page does not flash.
        ...switch ((listening.value, listening.hasError)) {
          (final value?, _) when !value.hasPlays => [
            const SliverToBoxAdapter(child: _ListeningEmptyCard()),
          ],
          (final value?, _) => [ListeningCardsSliver(listening: value)],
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
        if (library != null) ...[
          SliverToBoxAdapter(child: _SectionHeading(l10n.statsYourLibrary)),
          SliverToBoxAdapter(child: LibraryTotalCard(songCount: library.songCount)),
          if (isAiOn) ...[
            SliverToBoxAdapter(child: VocalsSplitCard(library: library)),
            SliverToBoxAdapter(
              child: LabelCountsCard(
                title: l10n.statsTopStyles,
                counts: library.topStyles,
                library: library,
              ),
            ),
            SliverToBoxAdapter(
              child: LabelCountsCard(
                title: l10n.statsMoods,
                counts: [
                  for (final count in library.moods)
                    (name: l10n.moodName(count.label), songCount: count.songCount),
                ],
                library: library,
              ),
            ),
            SliverToBoxAdapter(
              child: LabelCountsCard(
                title: l10n.statsTopLanguages,
                counts: [
                  for (final count in library.topLanguages)
                    (name: languageName(count.label, l10n), songCount: count.songCount),
                ],
                library: library,
              ),
            ),
          ],
        ],
        const SliverToBoxAdapter(child: SizedBox(height: AppSizes.scrollEndGap)),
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
    padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 16, AppSpacing.textSide, 10),
    child: Semantics(
      header: true,
      child: Text(
        title,
        style: context.appText.statsSection.copyWith(color: context.colors.onSurface),
      ),
    ),
  );
}

class _ListeningEmptyCard extends StatelessWidget {
  const _ListeningEmptyCard();

  /// The card's 20 plus the design's `.empty` padding 16 8 inside it.
  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 36, horizontal: 28);

  /// `.empty`: icon 40 in `primary` with 4 below, 8 between the lines.
  static const double _iconSize = 40;
  static const double _gap = 8;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return StatsCard(
      padding: _padding,
      child: Column(
        children: [
          Icon(AppIcons.headphones, size: _iconSize, color: colors.primary),
          const SizedBox(height: AppSpacing.xs + _gap),
          Semantics(
            header: true,
            child: Text(
              l10n.statsListeningEmptyTitle,
              textAlign: TextAlign.center,
              style: context.appText.emptyStateTitle.copyWith(color: colors.onSurface),
            ),
          ),
          const SizedBox(height: _gap),
          Text(
            l10n.statsListeningEmptyText,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
