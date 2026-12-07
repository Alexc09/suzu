import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_dimensions.dart';
import '../../core/widgets/soft_buttons.dart';
import '../../data/logic/song_sort.dart';
import '../../shared/song_lists/active_filter_chips.dart';
import '../../shared/song_lists/song_entries_sliver.dart';
import '../../shared/song_lists/sort_sheet.dart';
import 'order/movable_songs.dart';
import 'playlist_widgets.dart';
import 'shown_songs.dart';

/// The songs on the page of a normal or a smart playlist: Sort and Filter, the filters that are
/// on, then the songs that pass them.
class PlaylistSongsSliver extends ConsumerStatefulWidget {
  const PlaylistSongsSliver({
    super.key,
    required this.playlist,
    required this.listKey,
    required this.shown,
    required this.onPlay,
    this.onRemove,
    this.onHold,
    this.beforeSortOrFilter,
  });

  final PlaylistKey playlist;

  /// For selection mode and the In-list Undo strip.
  final Object listKey;
  final ShownSongs shown;

  /// Plays the shown songs from the one at this index.
  final ValueChanged<int> onPlay;

  /// "Remove from playlist"; null for a smart playlist.
  final ValueChanged<SongEntry>? onRemove;

  /// A song was held: returns whether songs can be dragged now. Null for a smart playlist, where
  /// holding selects.
  final bool Function()? onHold;

  /// Sort or Filter was tapped.
  final VoidCallback? beforeSortOrFilter;

  @override
  ConsumerState<PlaylistSongsSliver> createState() => _PlaylistSongsSliverState();
}

class _PlaylistSongsSliverState extends ConsumerState<PlaylistSongsSliver> {
  final GlobalKey _sortLine = GlobalKey();
  Animation<double>? _coveringPage;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final coveringPage = ModalRoute.of(context)?.secondaryAnimation;
    if (coveringPage == _coveringPage) return;
    _coveringPage?.removeStatusListener(_onCovered);
    _coveringPage = coveringPage?..addStatusListener(_onCovered);
  }

  @override
  void dispose() {
    _coveringPage?.removeStatusListener(_onCovered);
    super.dispose();
  }

  /// The filter ends when the user leaves the playlist for another page. Sheets and menus do not
  /// move this animation.
  void _onCovered(AnimationStatus status) {
    if (status.isCompleted) ref.read(playlistFilterProvider(widget.playlist).notifier).clear();
  }

  /// After a change of sort or filter the list starts again: a page scrolled past the Sort line
  /// goes back to it.
  void _scrollBackToSortLine() {
    final sortLine = _sortLine.currentContext?.findRenderObject();
    if (sortLine == null || !sortLine.attached) return;
    final position = Scrollable.of(context).position;
    final clock = MediaQuery.paddingOf(Scaffold.of(context).context).top;
    final underTopBar =
        RenderAbstractViewport.of(sortLine).getOffsetToReveal(sortLine, 0).offset -
        clock -
        AppSizes.topBarHeight;
    if (position.pixels > underTopBar) position.jumpTo(underTopBar);
  }

  @override
  Widget build(BuildContext context) {
    final playlist = widget.playlist;
    final shown = widget.shown;
    ref.listen(playlistSortProvider(playlist), (_, _) => _scrollBackToSortLine());
    ref.listen(playlistFilterProvider(playlist), (_, _) => _scrollBackToSortLine());
    final filterScope = playlistFilterScope(playlist);
    final onRemove = widget.onRemove;
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: SoftButtonBar(
            key: _sortLine,
            sort: SongSortButton(
              scope: playlistSortScope(ref, playlist),
              beforeOpening: widget.beforeSortOrFilter,
            ),
            filter: SongFilterButton(scope: filterScope, beforeOpening: widget.beforeSortOrFilter),
          ),
        ),
        if (shown.isFilterActive) SliverToBoxAdapter(child: ActiveFilterChips(scope: filterScope)),
        if (shown.songIds.isEmpty)
          SliverToBoxAdapter(
            child: NoSongsMatchFilters(scope: filterScope, listKey: widget.listKey),
          )
        else if (widget.onHold case final onHold?)
          MovableSongs(
            playlistId: playlist.id,
            listKey: widget.listKey,
            shown: shown,
            onHold: onHold,
            rowBuilder: (entry, look) => PlaylistSongRow(
              song: entry.song,
              onTap: look.isOrdering ? null : () => widget.onPlay(entry.indexInSongs),
              onRemoveFromPlaylist: onRemove == null ? null : () => onRemove(entry),
              startsSelection: !shown.hasOrder && !look.isOrdering,
              moreBuilder: look.moreBuilder,
            ),
          )
        else
          SongEntriesSliver(
            listKey: widget.listKey,
            entries: shown.entries,
            songIds: shown.songIds,
            rowBuilder: (entry) =>
                PlaylistSongRow(song: entry.song, onTap: () => widget.onPlay(entry.indexInSongs)),
          ),
      ],
    );
  }
}
