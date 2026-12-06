import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'song_selection.dart';

/// Where a song row sits: its list and that list's songs in order. Selection mode uses it for
/// Select all; a delete uses it to put the In-list Undo strip where the row was.
@immutable
class SongListPlace {
  const SongListPlace(this.listKey, this.songIds);

  /// Any value that tells this list apart from the others on screen (e.g. `('playlist', 4)`);
  /// compared with `==`.
  final Object listKey;
  final List<int> songIds;
}

/// Wraps a list of [SongRow]s so a long-press on a row starts selection mode in this list, and
/// a delete knows where the row was. Rows outside one are never selectable.
class SelectableSongList extends StatelessWidget {
  const SelectableSongList({
    super.key,
    required this.listKey,
    required this.songIds,
    required this.child,
  });

  final Object listKey;

  /// Every song of the list, in the order shown.
  final List<int> songIds;
  final Widget child;

  static SongListPlace? placeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SongListScope>()?.place;

  /// Like [placeOf], without rebuilding the caller when the list changes (for tap handlers).
  static SongListPlace? readPlaceOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_SongListScope>()?.place;

  @override
  Widget build(BuildContext context) => Consumer(
    builder: (context, ref, child) {
      // Keeps Select all right when a song leaves the list during selection.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ref.read(songSelectionProvider.notifier).updateList(listKey, songIds);
      });
      return child!;
    },
    child: _SongListScope(place: SongListPlace(listKey, songIds), child: child),
  );
}

class _SongListScope extends InheritedWidget {
  const _SongListScope({required this.place, required super.child});

  final SongListPlace place;

  @override
  bool updateShouldNotify(_SongListScope oldWidget) =>
      oldWidget.place.listKey != place.listKey || !_sameIds(oldWidget.place.songIds, place.songIds);

  static bool _sameIds(List<int> a, List<int> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// The selectable song rows built right now, so a delete can tell whether the deleted row is on
/// screen (In-list Undo strip) or not (floating Undo card).
class SongRowLocator {
  final Map<(Object, int), BuildContext> _rows = {};

  void register(Object listKey, int songId, BuildContext context) =>
      _rows[(listKey, songId)] = context;

  void unregister(Object listKey, int songId, BuildContext context) {
    if (identical(_rows[(listKey, songId)], context)) _rows.remove((listKey, songId));
  }

  /// Whether the row of [songId] in [listKey] is built and at least partly inside its scroll
  /// view's visible part (above the bars that float over the list's bottom).
  bool isOnScreen(Object listKey, int songId) {
    final context = _rows[(listKey, songId)];
    if (context == null || !context.mounted) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return false;
    final rowTop = box.localToGlobal(Offset.zero).dy;
    final rowBottom = rowTop + box.size.height;
    final scrollable = Scrollable.maybeOf(context);
    final viewBox = scrollable?.context.findRenderObject();
    if (viewBox is! RenderBox || !viewBox.hasSize) return false;
    final viewTop = viewBox.localToGlobal(Offset.zero).dy;
    final viewBottom =
        viewTop + viewBox.size.height - MediaQuery.paddingOf(scrollable!.context).bottom;
    return rowBottom > viewTop + _edgeSlack && rowTop < viewBottom - _edgeSlack;
  }

  // A row showing only a sliver at the edge counts as off screen (design: 8 px).
  static const double _edgeSlack = 8;
}

final songRowLocatorProvider = Provider<SongRowLocator>((ref) => SongRowLocator());
