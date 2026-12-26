import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/mix_reason.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'home_ai_row.dart';
import 'home_analysis_indicator.dart';
import 'home_host.dart';
import 'home_mix_title.dart';
import 'home_rows_visibility.dart';
import 'home_state.dart';
import 'home_view_model.dart';

/// Home's AI part (spec §4.1 items 6–7): the analysis indicator, Row 1 and the two sound mixes, with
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
    final moreLike = state.moreLikeRow;

    void hideMoreLike() {
      rows.setMoreLikeHidden(isHidden: true);
      showAppSnackBar(
        context,
        message: l10n.homeRowHidden(l10n.homeMoreLikeTitle),
        onUndo: () => rows.setMoreLikeHidden(isHidden: false),
      );
    }

    Future<void> hideMix(HomeMixRow mix) async {
      final undo = await saveOrTell(context, () => viewModel.hideMix(mix.mixIndex));
      if (undo == null || !context.mounted) return;
      showAppSnackBar(context, message: l10n.homeMixHidden(homeMixTitle(l10n, mix)), onUndo: undo);
    }

    Future<void> toggleCollapsed(String rowKey) async {
      try {
        await rows.toggleCollapsed(rowKey);
      } on Exception catch (error) {
        // A full phone. The row stays as tapped, and the next change of a setting saves it.
        debugPrint('Could not save a collapsed row: $error');
      }
    }

    Widget aiRow({
      required String key,
      required String title,
      required String subtitle,
      required List<HomeSong> songs,
      required VoidCallback onHide,
      int titleMaxLines = 1,
      VoidCallback? onOpen,
      ListSource source = ListSource.other,
      int? listId,
      String? playingFrom,
    }) => HomeAiRow(
      key: ValueKey(key),
      title: title,
      subtitle: subtitle,
      songs: songs,
      titleMaxLines: titleMaxLines,
      isCollapsed: visibility.collapsedRows.contains(key),
      onToggleCollapsed: () => toggleCollapsed(key),
      onHide: onHide,
      onPlay: (index) =>
          viewModel.play(songs, index, playingFrom ?? title, source: source, listId: listId),
      onOpen: onOpen,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Only while analysing or waiting for charging (design item 8).
        const HomeAnalysisIndicator(),
        // `.airows`: 4 above the rows, 8 below them.
        const SizedBox(height: AppSpacing.xs),
        if (moreLike != null && !visibility.isMoreLikeHidden)
          aiRow(
            key: HomeRowKeys.moreLike,
            title: l10n.homeMoreLikeTitle,
            subtitle: l10n.homeMoreLikeSubtitle(moreLike.seed.title),
            songs: moreLike.songs,
            onHide: hideMoreLike,
          ),
        for (final mix in state.mixRows)
          _MixSlot(
            child: aiRow(
              key: HomeRowKeys.mix(mix.mixIndex),
              title: homeMixTitle(l10n, mix),
              playingFrom: homeMixMoodName(l10n, mix),
              subtitle: l10n.homeMixSubtitle(mix.songCount),
              songs: mix.songs,
              onHide: () => hideMix(mix),
              titleMaxLines: 2,
              onOpen: () => host.openSoundMix(context, mix.mixIndex),
              source: ListSource.mix,
              listId: mix.mixIndex,
            ),
          ),
        // Also with every mix hidden: "See all mixes" is where they come back.
        if (state.mixCount > 0)
          _MixFooter(state: state, onSeeAll: () => host.openAllSoundMixes(context)),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

/// One mix's place on Home: a hidden mix closes while the one that takes its place opens.
class _MixSlot extends StatelessWidget {
  const _MixSlot({required this.child});

  final Widget child;

  /// `setHidden` after 320 ms, `.pm-fade-in` 320 ms.
  static const Duration _change = Duration(milliseconds: 320);

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.isReduced(context) ? Duration.zero : _change,
    switchInCurve: Curves.easeOut,
    switchOutCurve: Curves.easeIn,
    layoutBuilder: (current, previous) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in previous) IgnorePointer(child: ExcludeSemantics(child: row)),
        ?current,
      ],
    ),
    transitionBuilder: (row, animation) => SizeTransition(
      sizeFactor: animation,
      child: FadeTransition(opacity: animation, child: row),
    ),
    child: child,
  );
}

/// `.smx-foot`: the reason line and "See all 8 mixes", 2 above, 12 below, 10 between.
class _MixFooter extends StatelessWidget {
  const _MixFooter({required this.state, required this.onSeeAll});

  final HomeState state;
  final VoidCallback onSeeAll;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    2,
    AppSpacing.textSide,
    AppSpacing.md,
  );
  static const double _gap = 10;

  /// `.smx-why`: 12/16, icon 16 at the top, 8 gap, 20 free at the end.
  static const double _iconSize = 16;
  static const double _reasonEndPadding = AppSpacing.textSide;

  /// `.smx-foot .pill-btn`: 36 high, padding 12 then 16, 13 dp text, icon 18.
  static const double _buttonHeight = 36;
  static const double _buttonFontSize = 13;
  static const double _buttonIconSize = 18;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (state.mixRows.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsetsDirectional.only(end: _reasonEndPadding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(AppIcons.schedule, size: _iconSize, color: colors.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      mixReasonText(l10n, (
                        kind: state.mixReason,
                        recentStyle: state.recentStyle,
                        partOfDay: state.partOfDay,
                      )),
                      style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: _gap),
          ],
          OutlinedButton.icon(
            onPressed: onSeeAll,
            icon: const Icon(AppIcons.gridView, size: _buttonIconSize),
            label: Text(
              l10n.homeSeeAllMixes(state.mixCount),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            style: ButtonStyle(
              minimumSize: const WidgetStatePropertyAll(Size(0, _buttonHeight)),
              // Still a 48 dp touch target.
              tapTargetSize: MaterialTapTargetSize.padded,
              padding: const WidgetStatePropertyAll(
                EdgeInsetsDirectional.fromSTEB(AppSpacing.md, 0, AppSpacing.lg, 0),
              ),
              textStyle: WidgetStatePropertyAll(
                textTheme.labelLarge?.copyWith(fontSize: _buttonFontSize),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
