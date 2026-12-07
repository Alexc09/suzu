import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/soft_buttons.dart';
import 'package:music_player/core/shuffle/shuffle_split_button.dart';

import 'package:music_player/core/shuffle/list_source.dart';
import 'package:music_player/shared/song_lists/active_filter_chips.dart';
import 'package:music_player/shared/song_lists/song_entries_sliver.dart';
import 'package:music_player/shared/song_lists/sort_sheet.dart';
import 'library_providers.dart';
import 'library_seams.dart';
import 'library_song_row.dart';
import 'song_list_page.dart';
import 'songs_tab_view_model.dart';

/// The Songs tab's list, for selection mode and the In-list Undo strip.
const Object librarySongsListKey = 'library-songs';

/// Library › Songs (spec §4.4): Sort, Filter and Shuffle, active filter chips, the count, then the songs with group headers.
class SongsTabSliver extends ConsumerWidget {
  const SongsTabSliver({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final view = ref.watch(songsTabProvider);
    return switch (view) {
      AsyncValue(:final value?) => _ready(context, ref, l10n, value),
      AsyncError() => SliverToBoxAdapter(
        child: EmptyState(
          icon: AppIcons.errorIcon,
          title: l10n.libraryLoadError,
          actions: [
            PillButton(
              label: l10n.libraryTryAgain,
              style: PillButtonStyle.tonal,
              onPressed: () => ref.invalidate(librarySongsProvider),
            ),
          ],
        ),
      ),
      _ => const SliverToBoxAdapter(child: ListSkeleton()),
    };
  }

  Widget _ready(BuildContext context, WidgetRef ref, AppLocalizations l10n, SongsTabView view) {
    if (view.totalSongCount == 0) {
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: AppIcons.libraryMusic,
          title: l10n.libraryNoMusicTitle,
          message: l10n.libraryNoMusicText,
        ),
      );
    }
    final actions = ref.watch(librarySongActionsProvider);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _ControlRow(view: view)),
        if (view.isFilterActive)
          SliverToBoxAdapter(child: ActiveFilterChips(scope: librarySongFilterScope)),
        SliverToBoxAdapter(child: _SongCount(view: view)),
        if (view.isFilterActive && view.shownSongCount == 0)
          SliverToBoxAdapter(
            child: NoSongsMatchFilters(scope: librarySongFilterScope, listKey: librarySongsListKey),
          )
        else
          SongEntriesSliver(
            listKey: librarySongsListKey,
            entries: view.entries,
            songIds: view.songIdsInOrder,
            rowBuilder: (entry) => Builder(
              builder: (rowContext) => LibrarySongRow(
                song: entry.song,
                onTap: () => actions.playSongs(
                  view.songIdsInOrder,
                  startIndex: entry.indexInSongs,
                  source: view.isFilterActive ? ListSource.other : ListSource.library,
                ),
                onMore: () => showLibrarySongMenu(rowContext, ref, entry.song),
              ),
            ),
          ),
      ],
    );
  }
}

/// "646 songs", or with a filter "8 of 646 songs".
class _SongCount extends StatelessWidget {
  const _SongCount({required this.view});
  final SongsTabView view;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 4, AppSpacing.textSide, 6),
      child: Text(
        view.isFilterActive
            ? l10n.librarySongsShownOf(view.shownSongCount, view.totalSongCount)
            : l10n.songCount(view.totalSongCount),
        style: context.appText.rowSubtitle.copyWith(color: context.colors.onSurfaceVariant),
      ),
    );
  }
}

class _ControlRow extends ConsumerWidget {
  const _ControlRow({required this.view});
  final SongsTabView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Without a filter the list is every song, so it shuffles the whole library (user decision
    // 2026-12-05); a filtered list shuffles only the songs shown.
    Future<void> shuffle({bool withOptions = false}) => ref
        .read(librarySongActionsProvider)
        .shuffleSongs(
          context,
          view.songIdsInOrder,
          isWholeLibrary: !view.isFilterActive,
          withOptions: withOptions,
          source: ListSource.library,
        );
    final hasSongs = view.shownSongCount > 0;
    return SoftButtonBar(
      sort: SongSortButton(
        scope: SongSortScope(
          songs: librarySongsProvider,
          choice: songSortProvider,
          onChanged: ref.read(songSortProvider.notifier).pick,
        ),
      ),
      filter: SongFilterButton(scope: librarySongFilterScope),
      shuffle: ShuffleSplitButton(
        isInBar: true,
        onShuffle: hasSongs ? () => shuffle() : null,
        onOptions: hasSongs ? () => shuffle(withOptions: true) : null,
      ),
    );
  }
}
