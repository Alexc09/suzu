import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_motion.dart';
import '../../../shared/song_lists/song_entries_sliver.dart';
import '../playlist_view_model.dart';
import '../shown_songs.dart';
import 'movable_song_row.dart';
import 'playlist_order.dart';
import 'song_order_sliver.dart';

/// The songs of a normal playlist. Holding one lifts it, if [onHold] lets the mode start (or it is
/// on); the others make room, and the page scrolls by itself near its bars.
class MovableSongs extends ConsumerStatefulWidget {
  const MovableSongs({
    super.key,
    required this.playlistId,
    required this.listKey,
    required this.shown,
    required this.onHold,
    required this.rowBuilder,
  });

  final int playlistId;
  final Object listKey;
  final ShownSongs shown;

  /// A song was held outside the mode. Returns whether the mode started.
  final bool Function() onHold;
  final MovableSongRowBuilder rowBuilder;

  @override
  ConsumerState<MovableSongs> createState() => MovableSongsState();
}

class MovableSongsState extends ConsumerState<MovableSongs> with SingleTickerProviderStateMixin {
  /// The page scrolls when the finger is this near to a bar, faster the nearer it is.
  static const double _scrollEdge = 64;
  static const double _scrollMinSpeed = 180;
  static const double _scrollMaxSpeed = 1080;

  /// After a pause (a slow frame) the page does not jump.
  static const double _longestStepSeconds = 0.05;

  /// Space kept around a song moved with a key.
  static const double _revealMargin = 24;

  final GlobalKey _sliverKey = GlobalKey();

  /// The entry of the song that is dragged.
  final ValueNotifier<int?> lifted = ValueNotifier(null);

  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  /// The finger, on the screen.
  double _fingerY = 0;

  /// From the top of the lifted row to the finger.
  double _grab = 0;
  int _placeAtLift = 0;

  RenderSongOrderSliver? get _sliver =>
      _sliverKey.currentContext?.findRenderObject() as RenderSongOrderSliver?;

  PlaylistOrderNotifier get _order => ref.read(playlistOrderProvider(widget.playlistId).notifier);

  PlaylistKey get _playlist => (isSmart: false, id: widget.playlistId);

  /// With the moves the next frame will show; `widget.shown` is what is laid out.
  ShownSongs? get _newest => ref.read(shownSongsProvider(_playlist)).value;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    lifted.dispose();
    super.dispose();
  }

  // ---- dragging ----

  void hold(int entryId, double fingerY) {
    if (lifted.value != null) return;
    final isOn = ref.read(playlistOrderProvider(widget.playlistId)).isOn;
    if (!isOn && !widget.onHold()) return;
    final sliver = _sliver;
    final place = widget.shown.placeOfEntry(entryId);
    final row = place == null ? null : sliver?.rowAt(place);
    if (sliver == null || place == null || row == null) return;
    Feedback.forLongPress(context);
    _fingerY = fingerY;
    _grab = _fingerInList(sliver) - sliver.lift(row);
    _placeAtLift = place;
    lifted.value = entryId;
    _startTicker();
  }

  void dragTo(int entryId, double fingerY) {
    if (lifted.value == entryId) _fingerY = fingerY;
  }

  /// [isCancelled]: the phone took the touch away, so the song goes back.
  void drop(int entryId, {bool isCancelled = false}) {
    if (lifted.value != entryId) return;
    if (isCancelled) _order.move(entryId, _placeAtLift);
    lifted.value = null;
    _sliver?.release(slides: !AppMotion.isReduced(context));
    if (_newest?.placeOfEntry(entryId) != _placeAtLift) _announcePlace(entryId);
  }

  double _fingerInView() => (Scrollable.of(context).context.findRenderObject()! as RenderBox)
      .globalToLocal(Offset(0, _fingerY))
      .dy;

  double _listTopInView(RenderSongOrderSliver sliver) =>
      sliver.constraints.precedingScrollExtent - Scrollable.of(context).position.pixels;

  double _fingerInList(RenderSongOrderSliver sliver) => _fingerInView() - _listTopInView(sliver);

  /// The part of the page that no bar floats over.
  ({double top, double bottom}) _free() {
    final height = Scrollable.of(context).position.viewportDimension;
    return (
      top: MediaQuery.paddingOf(Scaffold.of(context).context).top + AppSizes.topBarHeight,
      bottom: height - MediaQuery.paddingOf(context).bottom,
    );
  }

  void _startTicker() {
    if (_ticker.isActive) return;
    _lastTick = Duration.zero;
    _ticker.start();
  }

  /// Once a frame, before the list is laid out: every step sees the places the last one made.
  void _onTick(Duration now) {
    final sliver = _sliver;
    final entryId = lifted.value;
    final seconds = (now - _lastTick).inMicroseconds / Duration.microsecondsPerSecond;
    _lastTick = now;
    sliver?.tick(now);
    if (sliver != null && entryId != null) {
      final row = sliver.lifted;
      if (row != null && row.hasSize) {
        _scrollNearBars(sliver, seconds.clamp(0, _longestStepSeconds));
        _follow(sliver, row, entryId);
        return;
      }
      // The song left the playlist while it was dragged.
      sliver.release(slides: false);
      lifted.value = null;
    }
    if (sliver == null || !sliver.isMoving) _ticker.stop();
  }

  void _scrollNearBars(RenderSongOrderSliver sliver, double seconds) {
    final free = _free();
    final finger = _fingerInView();
    final tooHigh = free.top + _scrollEdge - finger;
    final tooLow = finger - (free.bottom - _scrollEdge);
    final depth = tooHigh > 0 ? tooHigh : tooLow;
    if (depth <= 0) return;
    // The list's own start is in view: the page does not run on to its picture.
    if (tooHigh > 0 && _listTopInView(sliver) > free.top + _scrollEdge) return;
    final share = (depth / _scrollEdge).clamp(0.0, 1.0);
    final speed = _scrollMinSpeed + share * (_scrollMaxSpeed - _scrollMinSpeed);
    _scrollBy((tooHigh > 0 ? -speed : speed) * seconds);
  }

  void _scrollBy(double distance) {
    final position = Scrollable.of(context).position;
    final target = (position.pixels + distance).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target != position.pixels) position.jumpTo(target);
  }

  /// Puts the lifted [row] under the finger, and the gap at the place nearest to it.
  void _follow(RenderSongOrderSliver sliver, RenderBox row, int entryId) {
    var top = _fingerInList(sliver) - _grab;
    var gap = sliver.placeOf(row);
    var steps = 0;
    var next = sliver.childAfter(row);
    while (next != null && top > gap + next.size.height / 2) {
      gap += next.size.height;
      steps++;
      next = sliver.childAfter(next);
    }
    var previous = sliver.childBefore(row);
    while (steps <= 0 && previous != null && top < gap - previous.size.height / 2) {
      gap -= previous.size.height;
      steps--;
      previous = sliver.childBefore(previous);
    }
    final place = sliver.indexOf(row) + steps;
    if (place == 0 && top < gap) top = gap;
    if (place == widget.shown.songIds.length - 1 && top > gap) top = gap;
    sliver.moveLifted(top);
    if (steps != 0) _order.move(entryId, place);
  }

  // ---- keys and screen readers ----

  void moveBy(int entryId, int steps) {
    if (lifted.value != null) return;
    final from = _newest?.placeOfEntry(entryId);
    if (from == null) return;
    if (_order.move(entryId, from + steps)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(entryId));
    }
    _announcePlace(entryId);
  }

  void _reveal(int entryId) {
    final sliver = mounted ? _sliver : null;
    final place = widget.shown.placeOfEntry(entryId);
    final row = place == null ? null : sliver?.rowAt(place);
    if (sliver == null || row == null) return;
    final free = _free();
    final top = _listTopInView(sliver) + sliver.placeOf(row);
    final above = top - _revealMargin - free.top;
    final below = top + row.size.height + _revealMargin - free.bottom;
    if (above < 0) {
      _scrollBy(above);
    } else if (below > 0) {
      _scrollBy(below);
    }
  }

  void _announcePlace(int entryId) {
    final shown = _newest;
    final place = shown?.placeOfEntry(entryId);
    if (shown == null || place == null) return;
    final songs = ref.read(playlistViewModelProvider(widget.playlistId)).songs;
    final title = songs.firstWhere((song) => song.id == shown.songIds[place]).title;
    SemanticsService.sendAnnouncement(
      View.of(context),
      AppLocalizations.of(context).playlistsSongAt(title, place + 1, shown.songIds.length),
      Directionality.of(context),
      assertiveness: Assertiveness.assertive,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(playlistOrderProvider(widget.playlistId), (before, now) {
      if (!now.isOn) {
        if (lifted.value case final entryId?) drop(entryId);
      }
      if (now.entryIds == null || identical(now.entryIds, before?.entryIds)) return;
      if (AppMotion.isReduced(context)) return;
      _sliver?.slideToNewPlaces();
      _startTicker();
    });
    final shown = widget.shown;
    return SongEntriesSliver(
      listKey: widget.listKey,
      entries: shown.entries,
      songIds: shown.songIds,
      rowKey: (entry) => ValueKey(shown.entryIdOf(entry)),
      sliverBuilder: (delegate) => SongOrderSliver(key: _sliverKey, delegate: delegate),
      rowBuilder: (entry) => MovableSongRow(
        list: this,
        playlistId: widget.playlistId,
        entryId: shown.entryIdOf(entry)!,
        place: entry.indexInSongs,
        songCount: shown.songIds.length,
        hasOrder: shown.hasOrder,
        title: entry.song.title,
        builder: (look) => widget.rowBuilder(entry, look),
      ),
    );
  }
}
