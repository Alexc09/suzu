import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/mix_card.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/settings/hidden_mixes_store.dart';
import '../../platform/artwork_cache.dart';
import '../../core/format/mix_reason.dart';
import 'mix_wording.dart';
import 'sound_mix_header.dart' show MixInfoLine;
import 'mixes_view_model.dart';
import 'sound_mix_page.dart';

/// Every sound mix the app found (spec §4.2): the ones on Home first, then the rest.
class AllSoundMixesPage extends ConsumerWidget {
  const AllSoundMixesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mixes = ref.watch(mixesViewModelProvider);
    return TabPageScaffold(
      title: l10n.mixesAllTitle,
      slivers: [
        SliverToBoxAdapter(child: LargePageTitle(l10n.mixesAllTitle)),
        switch (mixes) {
          AsyncValue(:final value?) when value.isEmpty => SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.autoAwesome,
              title: l10n.mixesEmptyTitle,
              message: l10n.mixesEmptyMessage,
            ),
          ),
          AsyncValue(:final value?) => _MixList(state: value),
          AsyncError() => SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.errorIcon,
              title: l10n.mixesLoadError,
              actions: [
                PillButton(
                  label: l10n.mixesTryAgain,
                  icon: AppIcons.refresh,
                  style: PillButtonStyle.tonal,
                  onPressed: () => ref.invalidate(mixesViewModelProvider),
                ),
              ],
            ),
          ),
          _ => const SliverToBoxAdapter(child: ListSkeleton()),
        },
      ],
    );
  }
}

class _MixList extends StatelessWidget {
  const _MixList({required this.state});

  final MixesState state;

  /// `.smx-all > .smx-why`: 6 dp up into the heading's 12 below, 20 at the sides, 12 below;
  /// 12/16 with a 16 dp schedule icon, 8 apart. Moved up by a translate, so the bottom padding
  /// gives back the 6 dp.
  static const EdgeInsets _whyPadding = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    0,
    AppSpacing.textSide,
    AppSpacing.md + _whyPullUp,
  );
  static const double _whyPullUp = -6;
  static const double _whyIconSize = 16;

  /// `.smx-hid .smx-card`.
  static const double _hiddenOpacity = 0.8;

  /// `.smx-note`: 6 above, 24 at the sides, 8 below, 12/17.
  static const EdgeInsets _footnotePadding = EdgeInsets.fromLTRB(24, 6, 24, AppSpacing.sm);
  static const double _footnoteLineHeight = 17;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final small = Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant);
    return SliverList.list(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 4, AppSpacing.textSide, 16),
          child: MixInfoLine(text: l10n.mixesInfo(state.groupedSongCount)),
        ),
        if (state.onHome.isNotEmpty) ...[
          SectionHeader(title: l10n.mixesOnHomeNow),
          Transform.translate(
            offset: const Offset(0, _whyPullUp),
            child: Padding(
              padding: _whyPadding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(AppIcons.schedule, size: _whyIconSize, color: colors.onSurfaceVariant),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(mixReasonText(l10n, state.reason), style: small)),
                ],
              ),
            ),
          ),
          for (final mix in state.onHome) _MixCardItem(mix: mix),
        ],
        if (state.others.isNotEmpty) ...[
          SectionHeader(title: l10n.mixesMore, trailing: '${state.others.length}'),
          for (final mix in state.others) _MixCardItem(mix: mix),
        ],
        if (state.hidden.isNotEmpty) ...[
          SectionHeader(title: l10n.mixesHiddenFromHome, trailing: '${state.hidden.length}'),
          for (final mix in state.hidden) ...[
            Opacity(
              opacity: _hiddenOpacity,
              child: _MixCardItem(mix: mix),
            ),
            _ShowOnHomeButton(mix: mix),
          ],
        ],
        Padding(
          padding: _footnotePadding,
          child: Text(
            l10n.mixesFootnote,
            style: small.copyWith(height: _footnoteLineHeight / small.fontSize!),
          ),
        ),
      ],
    );
  }
}

/// "Show on Home again" under a hidden mix (design `.smx-unhide`).
class _ShowOnHomeButton extends ConsumerWidget {
  const _ShowOnHomeButton({required this.mix});

  final MixView mix;

  static const double _height = 44;

  /// 6 under the card, whose own margin is 10 and the button's touch area 2 more; 14 below.
  static const double _pullUp = 6;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.only(
    start: AppSpacing.lg,
    end: AppSpacing.lg,
    bottom: 14 - _pullUp - (AppSizes.minTouchTarget - _height) / 2,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final title = mix.fullTitle(l10n);
    Future<void> showAgain() async {
      final hiddenMixes = ref.read(hiddenMixesProvider.notifier);
      final isSaved = await saveOrTell(context, () async {
        await hiddenMixes.showAgain(mix.hiddenCode!);
        return true;
      });
      if (isSaved == null || !context.mounted) return;
      showAppSnackBar(
        context,
        message: l10n.mixesShowsOnHomeAgain(title),
        onUndo: () => hiddenMixes.hideAgain(mix.hiddenCode!),
      );
    }

    return Transform.translate(
      offset: const Offset(0, -_pullUp),
      child: Padding(
        padding: _padding,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            label: l10n.mixesShowOnHomeLabel(title),
            button: true,
            excludeSemantics: true,
            onTap: showAgain,
            child: PillButton(
              label: l10n.mixesShowOnHome,
              icon: AppIcons.visibility,
              style: PillButtonStyle.outline,
              height: _height,
              onPressed: showAgain,
            ),
          ),
        ),
      ),
    );
  }
}

class _MixCardItem extends ConsumerWidget {
  const _MixCardItem({required this.mix});

  final MixView mix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return MixCard(
      title: mix.fullTitle(l10n),
      songCount: mix.songIds.length,
      singingCount: mix.singingCount,
      mood: mix.cardMood,
      isOnHome: mix.isOnHome,
      guess: mix.guessLine(l10n),
      covers: [
        for (final song in mix.exampleSongs)
          CoverArt(
            seedKey: '${song.id}',
            title: song.title,
            artworkBytes: ref
                .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: mixArtworkPx)))
                .value,
          ),
      ],
      onTap: () => Navigator.of(context).push(soundMixRoute(mix.mixIndex)),
    );
  }
}
