import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/analysis/analysis_running.dart';
import 'home_ai_row.dart';
import 'home_analysis_chip.dart';
import 'home_host.dart';
import 'home_rows_visibility.dart';
import 'home_state.dart';
import 'home_view_model.dart';

/// Home's AI part (spec §4.1 items 6–7): the analysis chip, Row 1 and the two sound mixes, with
/// the line that says why these mixes and "See all 8 mixes". Gone when the AI switch is off.
class HomeAiSection extends ConsumerWidget {
  const HomeAiSection({super.key, required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(aiEnabledProvider)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final visibility = ref.watch(homeRowsVisibilityProvider);
    final rows = ref.read(homeRowsVisibilityProvider.notifier);
    final viewModel = ref.read(homeViewModelProvider.notifier);
    final host = ref.read(homeHostProvider);
    // Only while the phone analyses: imported tags that cover part of the library are not a
    // running analysis, and "0 of 650 songs analysed" would promise work that is not happening.
    final isAnalysing = ref.watch(isAnalysisRunningProvider).value ?? false;
    final showsChip =
        isAnalysing &&
        state.analysedSongCount < state.songCount &&
        !visibility.isAnalysisChipHidden;
    final moreLike = state.moreLikeRow;

    void hideRow(String key, String title) {
      rows.setHidden(key, isHidden: true);
      showAppSnackBar(
        context,
        message: l10n.homeRowHidden(title),
        onUndo: () => rows.setHidden(key, isHidden: false),
      );
    }

    Widget aiRow({
      required String key,
      required String title,
      required String subtitle,
      required List<HomeSong> songs,
      int titleMaxLines = 1,
      VoidCallback? onOpen,
    }) => HomeAiRow(
      title: title,
      subtitle: subtitle,
      songs: songs,
      titleMaxLines: titleMaxLines,
      isCollapsed: visibility.collapsedRows.contains(key),
      onToggleCollapsed: () => rows.toggleCollapsed(key),
      onHide: () => hideRow(key, title),
      onPlay: (index) => viewModel.play(songs, index, title),
      onOpen: onOpen,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showsChip)
          HomeAnalysisChip(
            analysedCount: state.analysedSongCount,
            songCount: state.songCount,
            isExpanded: visibility.isAnalysisChipExpanded,
            onToggleExpanded: rows.toggleAnalysisChipExpanded,
            onHide: () {
              rows.setAnalysisChipHidden(true);
              showAppSnackBar(
                context,
                message: l10n.homeAnalysisHidden,
                onUndo: () => rows.setAnalysisChipHidden(false),
              );
            },
          ),
        const SizedBox(height: AppSpacing.sm),
        if (moreLike != null &&
            !visibility.hiddenRows.contains(HomeRowKeys.moreLike))
          aiRow(
            key: HomeRowKeys.moreLike,
            title: l10n.homeMoreLikeTitle,
            subtitle: l10n.homeMoreLikeSubtitle(moreLike.seed.title),
            songs: moreLike.songs,
          ),
        for (final mix in state.mixRows)
          if (!visibility.hiddenRows.contains(HomeRowKeys.mix(mix.mixIndex)))
            aiRow(
              key: HomeRowKeys.mix(mix.mixIndex),
              title: l10n.homeMixTitle(
                mix.mood == MixMood.calm
                    ? l10n.mixMoodCalm
                    : l10n.mixMoodEnergetic,
                mix.names.join(l10n.homeMixNamesSeparator),
              ),
              subtitle: l10n.homeMixSubtitle(mix.songCount),
              songs: mix.songs,
              titleMaxLines: 2,
              onOpen: () => host.openSoundMix(context, mix.mixIndex),
            ),
        if (state.mixRows.isNotEmpty)
          _MixFooter(
            state: state,
            onSeeAll: () => host.openAllSoundMixes(context),
          ),
      ],
    );
  }
}

class _MixFooter extends StatelessWidget {
  const _MixFooter({required this.state, required this.onSeeAll});

  final HomeState state;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final reason = switch (state.mixReason) {
      HomeMixReason.library => l10n.homeMixWhyLibrary,
      HomeMixReason.recentListening => l10n.homeMixWhyRecent,
      HomeMixReason.recentListeningLateNight => l10n.homeMixWhyLateNight,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        4,
        AppSpacing.textSide,
        8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(AppIcons.schedule, size: 16, color: colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  reason,
                  style: context.appText.note.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          PillButton(
            label: l10n.homeSeeAllMixes(state.mixCount),
            style: PillButtonStyle.outline,
            isSmall: true,
            onPressed: onSeeAll,
          ),
        ],
      ),
    );
  }
}
