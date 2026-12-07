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
import '../../core/widgets/section_header.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/page_bar.dart';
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
    return PageScaffold(
      title: l10n.mixesAllTitle,
      body: switch (mixes) {
        AsyncData(:final value) when value.isEmpty => PageStillContent(
          child: Center(
            child: SingleChildScrollView(
              child: EmptyState(
                icon: AppIcons.autoAwesome,
                title: l10n.mixesEmptyTitle,
                message: l10n.mixesEmptyMessage,
              ),
            ),
          ),
        ),
        AsyncData(:final value) => _MixList(state: value),
        AsyncError() => PageStillContent(
          child: Center(
            child: SingleChildScrollView(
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
          ),
        ),
        _ => const PageStillContent(child: SingleChildScrollView(child: ListSkeleton())),
      },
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

  /// `.smx-note`: 6 above, 24 at the sides, 8 below, 12/17.
  static const EdgeInsets _footnotePadding = EdgeInsets.fromLTRB(24, 6, 24, AppSpacing.sm);
  static const double _footnoteLineHeight = 17;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final small = Theme.of(context).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant);
    return PageListView(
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
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => SoundMixPage(mixIndex: mix.mixIndex))),
    );
  }
}
