import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../data/settings/settings_providers.dart';
import 'home_access_banner.dart';
import 'home_ai_section.dart';
import 'home_carousel.dart';
import 'home_host.dart';
import 'home_library_links.dart';
import 'home_library_tiles.dart';
import 'home_song_strip.dart';
import 'home_state.dart';
import 'home_view_model.dart';

/// The Home tab (spec §4.1): recent plays, favourites, most played, and up to 3 AI rows. The
/// wordmark sits in the top bar; the body has none (design change 2026-12-05).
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
                onTurnOn: () => ref.read(homeViewModelProvider.notifier).requestMusicAccess(),
              ),
            ),
          if (state.hasNoSongs)
            SliverToBoxAdapter(child: _NoMusic(host: ref.read(homeHostProvider)))
          else ...[
            SliverToBoxAdapter(child: _ListeningSections(state: state)),
            SliverToBoxAdapter(child: HomeAiSection(state: state)),
            SliverToBoxAdapter(child: _YourLibrary(state: state)),
          ],
        ],
      ],
    );
  }
}

class _NoMusic extends ConsumerWidget {
  const _NoMusic({required this.host});

  final HomeHost host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final looksInBoth = ref.watch(looksInMusicAndDownloadProvider).value ?? true;
    return EmptyState(
      // Design: 96 above the icon on an empty library.
      padding: const EdgeInsets.fromLTRB(32, 96, 32, 48),
      icon: AppIcons.libraryMusic,
      title: l10n.homeNoMusicTitle,
      message: looksInBoth ? l10n.homeNoMusicMessage : l10n.musicPlacesNoSongs,
      actions: [
        PillButton(
          label: l10n.homeChooseFolder,
          icon: AppIcons.folder,
          onPressed: () => host.chooseMusicFolder(context),
        ),
        PillButton(
          label: l10n.homeScanAgain,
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
          _RecentEmptyNote(l10n.homeRecentEmpty)
        else
          HomeCarousel(
            songs: state.recentlyPlayed,
            onPlay: (index) => viewModel.play(
              state.recentlyPlayed,
              index,
              l10n.homeRecentlyPlayed,
              source: ListSource.recentlyPlayed,
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
        _SmallSection(
          header: SmallSectionHeader(
            icon: AppIcons.favorite,
            isIconFilled: true,
            title: l10n.homeFavourites,
            trailing: state.favouriteCount == 0 ? null : l10n.songCount(state.favouriteCount),
          ),
          body: state.favourites.isEmpty
              ? _Note(l10n.homeFavouritesEmpty)
              : _StripWithGap(
                  HomeSongStrip(
                    songs: state.favourites,
                    onPlay: (index) => viewModel.play(
                      state.favourites,
                      index,
                      l10n.homeFavourites,
                      source: ListSource.favourites,
                    ),
                  ),
                ),
        ),
        _SmallSection(
          header: SmallSectionHeader(icon: AppIcons.trendingUp, title: l10n.homeMostPlayed),
          body: mostPlayed.isEmpty
              ? _Note(state.hasHistory ? l10n.homeMostPlayedEmpty : l10n.homeMostPlayedNoHistory)
              : _StripWithGap(
                  HomeSongStrip(
                    songs: mostPlayed,
                    secondLines: [
                      for (final played in state.mostPlayed) l10n.homePlayCount(played.playCount),
                    ],
                    onPlay: (index) => viewModel.play(
                      mostPlayed,
                      index,
                      l10n.homeMostPlayed,
                      source: ListSource.mostPlayed,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

/// Favourites or Most played: 4 dp above and below, like the design's `.mini-sec`.
class _SmallSection extends StatelessWidget {
  const _SmallSection({required this.header, required this.body});

  final Widget header;
  final Widget body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [header, body]),
  );
}

/// A strip of song cards with the design's 12 dp below it (`.strip` bottom padding).
class _StripWithGap extends StatelessWidget {
  const _StripWithGap(this.strip);

  final Widget strip;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: strip,
  );
}

/// "Your library": the heading, the Shuffle all, Favourites and Folders tiles, and with the AI
/// features on the card of the music map.
class _YourLibrary extends ConsumerWidget {
  const _YourLibrary({required this.state});

  final HomeState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title: l10n.homeYourLibrary),
        HomeLibraryTiles(
          songCount: state.songCount,
          folderCount: state.folderCount,
          onShuffleAll: () => ref.read(homeHostProvider).shuffleWholeLibrary(context),
          onOpenFavourites: () => ref.read(homeLibraryLinksProvider).openFavourites(context),
          onOpenFolders: () => ref.read(homeLibraryLinksProvider).openFolders(context),
        ),
        if (ref.watch(aiEnabledProvider))
          ref
              .read(homeLibraryLinksProvider)
              .musicMapCard(hasAnalysedSongs: state.analysedSongCount > 0),
      ],
    );
  }
}

/// Recently played with no plays yet: the design's plain `.note`, 12 above and below, 14/20.
class _RecentEmptyNote extends StatelessWidget {
  const _RecentEmptyNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide, vertical: AppSpacing.md),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}

/// The note in an empty Favourites or Most played section (`.mini-sec .note`): lined up under
/// the heading's text, past its 18 dp icon and 10 dp gap.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  static const double _start = 48;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.fromSTEB(_start, 0, AppSpacing.textSide, AppSpacing.sm),
    child: Text(text, style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant)),
  );
}
