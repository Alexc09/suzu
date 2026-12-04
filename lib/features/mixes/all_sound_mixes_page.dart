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
import 'mix_wording.dart';
import 'mixes_view_model.dart';
import 'sound_mix_page.dart';

/// Every sound mix the app found (spec §4.2): the ones on Home first, then the rest.
class AllSoundMixesPage extends ConsumerWidget {
  const AllSoundMixesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mixes = ref.watch(mixesViewModelProvider);
    return Scaffold(
      appBar: PageBar(title: l10n.mixesAllTitle),
      body: switch (mixes) {
        AsyncData(:final value) when value.isEmpty => Center(
          child: SingleChildScrollView(
            child: EmptyState(
              icon: AppIcons.autoAwesome,
              title: l10n.mixesEmptyTitle,
              message: l10n.mixesEmptyMessage,
            ),
          ),
        ),
        AsyncData(:final value) => _MixList(state: value),
        AsyncError() => Center(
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
        _ => const SingleChildScrollView(child: ListSkeleton()),
      },
    );
  }
}

class _MixList extends StatelessWidget {
  const _MixList({required this.state});

  final MixesState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final note = context.appText.note.copyWith(
      color: context.colors.onSurfaceVariant,
    );
    return ListView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            4,
            AppSpacing.textSide,
            16,
          ),
          child: Text(l10n.mixesInfo(state.groupedSongCount), style: note),
        ),
        if (state.onHome.isNotEmpty) ...[
          SectionHeader(title: l10n.mixesOnHomeNow),
          for (final mix in state.onHome) _MixCardItem(mix: mix),
        ],
        if (state.others.isNotEmpty) ...[
          SectionHeader(
            title: l10n.mixesMore,
            trailing: '${state.others.length}',
          ),
          for (final mix in state.others) _MixCardItem(mix: mix),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            8,
            AppSpacing.textSide,
            0,
          ),
          child: Text(l10n.mixesFootnote, style: note),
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
                .watch(
                  artworkProvider((
                    mediaStoreId: song.mediaStoreId,
                    sizePx: mixArtworkPx,
                  )),
                )
                .value,
          ),
      ],
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SoundMixPage(mixIndex: mix.mixIndex),
        ),
      ),
    );
  }
}
