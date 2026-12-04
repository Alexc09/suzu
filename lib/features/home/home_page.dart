import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../core/widgets/wordmark_slot.dart';
import 'home_access_banner.dart';
import 'home_ai_section.dart';
import 'home_carousel.dart';
import 'home_host.dart';
import 'home_song_strip.dart';
import 'home_state.dart';
import 'home_view_model.dart';

/// The Home tab (spec §4.1): recent plays, favourites, most played, and up to 3 AI rows.
class HomePage extends ConsumerWidget {
  const HomePage({super.key, this.scrollController});

  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final home = ref.watch(homeViewModelProvider);
    final state = home.value;
    return TabPageScaffold(
      showsWordmark: true,
      scrollController: scrollController,
      slivers: [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              4,
              AppSpacing.textSide,
              16,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: WordmarkSlot(),
            ),
          ),
        ),
        if (state == null && home.hasError)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.errorIcon,
              title: l10n.homeLoadError,
              actions: [
                PillButton(
                  label: l10n.homeTryAgain,
                  icon: AppIcons.refresh,
                  style: PillButtonStyle.tonal,
                  onPressed: () => ref.invalidate(homeViewModelProvider),
                ),
              ],
            ),
          )
        else if (state == null)
          const SliverToBoxAdapter(child: ListSkeleton())
        else ...[
          if (!state.hasMusicAccess)
            SliverToBoxAdapter(
              child: HomeAccessBanner(
                onTurnOn: () => ref
                    .read(homeViewModelProvider.notifier)
                    .requestMusicAccess(),
              ),
            ),
          if (state.hasNoSongs)
            SliverToBoxAdapter(
              child: _NoMusic(host: ref.read(homeHostProvider)),
            )
          else ...[
            SliverToBoxAdapter(child: _ListeningSections(state: state)),
            SliverToBoxAdapter(child: HomeAiSection(state: state)),
          ],
        ],
      ],
    );
  }
}

class _NoMusic extends StatelessWidget {
  const _NoMusic({required this.host});

  final HomeHost host;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: AppIcons.libraryMusic,
      title: l10n.homeNoMusicTitle,
      message: l10n.homeNoMusicMessage,
      actions: [
        PillButton(
          label: l10n.homeChooseFolder,
          icon: AppIcons.folder,
          onPressed: () => host.chooseMusicFolder(context),
        ),
        PillButton(
          label: l10n.homeScanAgain,
          icon: AppIcons.refresh,
          style: PillButtonStyle.outline,
          onPressed: host.scanAgain,
        ),
      ],
    );
  }
}

/// Recently played, Favourites and Most played this month.
class _ListeningSections extends ConsumerWidget {
  const _ListeningSections({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(homeViewModelProvider.notifier);
    final mostPlayed = [for (final played in state.mostPlayed) played.song];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.homeRecentlyPlayed),
        if (state.recentlyPlayed.isEmpty)
          _Note(l10n.homeRecentEmpty)
        else
          HomeCarousel(
            songs: state.recentlyPlayed,
            onPlay: (index) => viewModel.play(
              state.recentlyPlayed,
              index,
              l10n.homeRecentlyPlayed,
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        SmallSectionHeader(
          icon: AppIcons.favorite,
          isIconFilled: true,
          title: l10n.homeFavourites,
          trailing: state.favouriteCount == 0
              ? null
              : l10n.songCount(state.favouriteCount),
        ),
        if (state.favourites.isEmpty)
          _Note(l10n.homeFavouritesEmpty)
        else
          HomeSongStrip(
            songs: state.favourites,
            onPlay: (index) =>
                viewModel.play(state.favourites, index, l10n.homeFavourites),
          ),
        SmallSectionHeader(
          icon: AppIcons.trendingUp,
          title: l10n.homeMostPlayed,
        ),
        if (mostPlayed.isEmpty)
          _Note(
            state.hasHistory
                ? l10n.homeMostPlayedEmpty
                : l10n.homeMostPlayedNoHistory,
          )
        else
          HomeSongStrip(
            songs: mostPlayed,
            secondLines: [
              for (final played in state.mostPlayed)
                l10n.homePlayCount(played.playCount),
            ],
            onPlay: (index) =>
                viewModel.play(mostPlayed, index, l10n.homeMostPlayed),
          ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      2,
      AppSpacing.textSide,
      8,
    ),
    child: Text(
      text,
      style: context.appText.note.copyWith(
        color: context.colors.onSurfaceVariant,
      ),
    ),
  );
}
