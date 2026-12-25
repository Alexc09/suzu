import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/delete/in_list_undo.dart';
import '../../../core/selection/selectable_song_list.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/widgets/app_top_bar.dart';
import '../../../core/widgets/list_skeleton.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import '../../../data/queries/library_song.dart';
import '../../../shared/song_lists/library_song_row.dart';
import '../../../shared/song_lists/library_songs.dart';
import '../map_kind_look.dart';
import 'map_list_parts.dart';
import 'map_list_place.dart';
import 'map_list_sections.dart';

/// The music map as a list: a section per neighbourhood, biggest first, then the songs that are not
/// on the map yet, then those that could not be analysed, then a line about the long mixes. It is the
/// whole body of a page: it scrolls by itself and keeps clear of the bars given by `MediaQuery`'s
/// padding.
class MapListView extends ConsumerStatefulWidget {
  const MapListView({
    super.key,
    required this.map,
    this.openAt,
    this.onWalk,
    required this.onPlayKind,
    required this.onPlaySong,
    required this.onSongMenu,
  });

  final MusicMap map;

  /// The section the list starts at, with all its songs shown. Read once, when the list appears.
  /// Null, or a section without songs: the list starts at its top.
  final MapListPlace? openAt;

  /// "Walk between neighbourhoods". Null hides the row.
  final VoidCallback? onWalk;

  /// Play on a neighbourhood: all its songs in the map's order.
  final void Function(MapKind kind, List<int> songIds) onPlayKind;

  /// A tap on song number `index` of `songIds`: all songs of its section in the map's order, also
  /// those that are not shown.
  final void Function(MapListPlace place, List<int> songIds, int index) onPlaySong;

  /// ⋮ on a song. `rowContext` lies inside the list, as the shared song menu needs it for a delete.
  final void Function(BuildContext rowContext, LibrarySong song) onSongMenu;

  /// Tells this list apart for selection mode and the In-list Undo strip.
  static const Object listKey = 'music map list';

  @override
  ConsumerState<MapListView> createState() => _MapListViewState();
}

class _MapListViewState extends ConsumerState<MapListView> {
  static const _sectionGap = 18.0;

  /// While the list looks for its first place it builds everything above that place: about a
  /// dozen short sections, which this many dp hold also with very large text.
  static const _searchExtent = ScrollCacheExtent.pixels(20000);

  /// The rows of an open section meanwhile: enough to fill the tallest screen under its heading.
  static const _searchRows = 24;

  final _scroll = ScrollController();
  final _order = MapListOrder();
  final _sliverKeys = <MapListPlace, GlobalKey>{};
  late final Set<MapListPlace> _open = {?widget.openAt};

  /// The first frame with [MapListView.openAt] is not shown: only its layout says how far to scroll.
  late bool _isFindingPlace = widget.openAt != null;

  @override
  void initState() {
    super.initState();
    _order.follow(widget.map);
  }

  @override
  void didUpdateWidget(MapListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _order.follow(widget.map);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _goToFirstPlace(Duration _) {
    if (!mounted || !_isFindingPlace) return;
    if (_startOf(widget.openAt!) case final start?) {
      _scroll.jumpTo(math.min(start, _scroll.position.maxScrollExtent));
    }
    setState(() => _isFindingPlace = false);
  }

  /// How far to scroll to have the heading of [place] right under the bar's veil; null when it is not laid
  /// out.
  double? _startOf(MapListPlace place) {
    final sliver = _sliverKeys[place]?.currentContext?.findRenderObject();
    if (sliver is! RenderSliver) return null;
    final barEnd = MediaQuery.paddingOf(context).top + AppTopBar.veilOverhang;
    final start = sliver.constraints.precedingScrollExtent - barEnd;
    return math.max(0, start);
  }

  void _toggle(MapListPlace place) {
    if (_open.add(place)) {
      setState(() {});
      return;
    }
    final start = _startOf(place);
    setState(() => _open.remove(place));
    // The button was far below: back to the heading of its section.
    if (start != null && start < _scroll.offset) _scroll.jumpTo(start);
  }

  @override
  Widget build(BuildContext context) {
    final songsById = ref.watch(librarySongsByIdProvider).value;
    final padding = MediaQuery.paddingOf(context);
    if (songsById == null) {
      return Padding(
        padding: EdgeInsets.only(top: padding.top),
        child: const ListSkeleton(),
      );
    }
    final undo = ref.watch(inListUndoProvider);
    final undoPlace = undo == null || undo.listKey != MapListView.listKey
        ? null
        : _order.placeOf(undo.songId);
    final sections = _order.sections(isPresent: songsById.containsKey, open: _open);
    if (_isFindingPlace) WidgetsBinding.instance.addPostFrameCallback(_goToFirstPlace);
    return SelectableSongList(
      listKey: MapListView.listKey,
      // Only the rows on the page: Select all must not take songs behind "Show all".
      songIds: [for (final section in sections) ...section.shownSongIds],
      child: Opacity(
        opacity: _isFindingPlace ? 0 : 1,
        child: CustomScrollView(
          controller: _scroll,
          scrollCacheExtent: _isFindingPlace ? _searchExtent : null,
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(top: padding.top),
              sliver: SliverToBoxAdapter(child: MapListIntro(hasKinds: widget.map.onMapCount > 0)),
            ),
            if (widget.onWalk case final onWalk?)
              SliverToBoxAdapter(child: MapListWalkRow(onTap: onWalk)),
            for (final section in sections)
              _section(section, songsById, undo: section.place == undoPlace ? undo : null),
            if (widget.map.mixSongIds.length case final count when count > 0)
              SliverToBoxAdapter(child: MapListMixesLine(count: count)),
            SliverToBoxAdapter(child: SizedBox(height: padding.bottom + AppSizes.scrollEndGap)),
          ],
        ),
      ),
    );
  }

  /// Heading, songs, button. [undo] is the strip of a song deleted from this section; it stays when
  /// that was the last one.
  Widget _section(MapListSection section, Map<int, LibrarySong> songsById, {InListUndo? undo}) {
    final place = section.place;
    final allIds = section.songIds;
    final shownIds = section.shownSongIds;
    final rows = SongListWithStrip.from(undo, MapListView.listKey, shownIds);
    final rowCount = _isFindingPlace ? math.min(rows.itemCount, _searchRows) : rows.itemCount;
    final kind = switch (place) {
      MapListKind(:final kind) => kind,
      MapListNotYet() || MapListFailed() => null,
    };
    final hasHeading = allIds.isNotEmpty;
    final hasButton = section.canOpen;
    final firstRow = hasHeading ? 1 : 0;
    return SliverPadding(
      padding: EdgeInsets.only(bottom: hasHeading || rowCount > 0 ? _sectionGap : 0),
      sliver: SliverList.builder(
        key: _sliverKeys.putIfAbsent(place, GlobalKey.new),
        itemCount: firstRow + rowCount + (hasButton ? 1 : 0),
        itemBuilder: (context, itemIndex) {
          if (itemIndex < firstRow) {
            return MapListHeading(
              place: place,
              songCount: allIds.length,
              shade: mapKindShades(widget.map.songIdsByKind.keys)[kind] ?? 0,
              hasStylesApart: kind != null && widget.map.hasStylesOf(kind),
              onPlay: kind == null ? null : () => widget.onPlayKind(kind, allIds),
            );
          }
          final rowIndex = itemIndex - firstRow;
          if (rowIndex >= rowCount) {
            return MapListMoreButton(
              place: place,
              songCount: allIds.length,
              isOpen: section.isOpen,
              onPressed: () => _toggle(place),
            );
          }
          if (rows.isStrip(rowIndex)) return InListUndoStrip(undo: undo!);
          final songIndex = rows.songIndex(rowIndex);
          final song = songsById[shownIds[songIndex]]!;
          return Builder(
            builder: (rowContext) => LibrarySongRow(
              song: song,
              onTap: () => widget.onPlaySong(place, allIds, songIndex),
              onMore: () => widget.onSongMenu(rowContext, song),
            ),
          );
        },
      ),
    );
  }
}
