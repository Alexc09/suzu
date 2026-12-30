import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../data/chords/chord_timeline.dart';
import 'build_on_change.dart';
import 'chord_beat_box.dart';
import 'chords_now_button.dart';
import 'look_ahead.dart';
import 'shown_chords.dart';
import 'song_follower.dart';

enum ChordTableSizes {
  normal(rowHeight: 56, nameSize: 26, numeralSize: 13, columns: 4),
  low(rowHeight: 44, nameSize: 26, numeralSize: 12, columns: 4),
  lowWithNumerals(rowHeight: 52, nameSize: 26, numeralSize: 12, columns: 4),
  largeText(rowHeight: 84, nameSize: 40, numeralSize: 24, columns: 4),
  landscape(rowHeight: 56, nameSize: 26, numeralSize: 13, columns: 8);

  const ChordTableSizes({
    required this.rowHeight,
    required this.nameSize,
    required this.numeralSize,
    required this.columns,
  });

  final double rowHeight;
  final double nameSize;
  final double numeralSize;
  final int columns;

  static const double gap = 6;

  double get rowStep => rowHeight + gap;
}

/// A box for each beat. The row playing now stays the second one. Scrolling looks ahead. No bar lines,
/// because the app does not know where a bar starts. Give it a key per [sizes].
class ChordTable extends StatefulWidget {
  const ChordTable({
    super.key,
    required this.chords,
    required this.song,
    required this.sizes,
    required this.side,
  });

  final ShownChords chords;
  final SongFollower song;
  final ChordTableSizes sizes;
  final EdgeInsets side;

  @override
  State<ChordTable> createState() => _ChordTableState();
}

class _ChordTableState extends State<ChordTable> with TickerProviderStateMixin {
  /// A longer way (the seek bar) is a jump.
  static const int _mostRowsToMove = 6;

  /// Closer to the song than this, the table counts as being there.
  static const double _awayFrom = 30;
  static const double _buttonBottom = 8;

  SongFollower get _song => widget.song;
  ChordTimeline get _timeline => widget.chords.timeline;
  double get _rowStep => widget.sizes.rowStep;

  /// The index in [ChordTimeline.items] for each box.
  late final List<int> _chordOfBox = [
    for (final (index, item) in _timeline.items.indexed)
      for (var box = 0; box < item.boxCount; box++) index,
  ];
  late final ValueNotifier<int> _box = ValueNotifier(_boxNow());

  /// The row at the top while the table follows the song; between two rows while it moves.
  late final AnimationController _topRow = AnimationController.unbounded(
    vsync: this,
    value: _topRowOf(_box.value),
  );
  late final LookAhead _look = LookAhead(
    vsync: this,
    isPlaying: _song.isPlaying,
    nowPlace: () => _topRow.value * _rowStep,
    lastPlace: () => _scroll.hasClients ? _scroll.position.maxScrollExtent : 0,
    isMotionReduced: () => AppMotion.isReduced(context),
  );
  late final Listenable _movement = Listenable.merge([_topRow, _look.place]);
  late final ScrollController _scroll = ScrollController(initialScrollOffset: _look.shownPlace);

  /// The table scrolls itself, not the user.
  bool _isOwnMove = false;

  @override
  void initState() {
    super.initState();
    final columns = widget.sizes.columns;
    if (_song.takeLookedAtBefore() case final before?) {
      _look.startAt(_timeline.beatAt(before) / columns * _rowStep);
    }
    _song.lookedAt = () => _look.place.value == null || _look.isGoingBack
        ? null
        : _timeline.timeAtBeat(_look.shownPlace / _rowStep * columns);
    _song.position.addListener(_onPosition);
    _movement.addListener(_follow);
  }

  @override
  void dispose() {
    _song.position.removeListener(_onPosition);
    _movement.removeListener(_follow);
    _look.dispose();
    _topRow.dispose();
    _scroll.dispose();
    _box.dispose();
    super.dispose();
  }

  /// The box of the beat playing now. It moves on every beat, also where a chord starts between two
  /// beats: that chord is in the box of the nearest one.
  int _boxNow() => _timeline.beatAt(_song.position.value).floor().clamp(0, _chordOfBox.length - 1);

  double _topRowOf(int box) => max(0, box ~/ widget.sizes.columns - 1).toDouble();

  void _onPosition() {
    _box.value = _boxNow();
    final from = _followedTopRow;
    final to = _topRowOf(_box.value);
    if (to == from) return;
    _followedTopRow = to;
    final moves =
        _look.place.value == null &&
        (to - from).abs() <= _mostRowsToMove &&
        !AppMotion.isReduced(context);
    if (moves) {
      _topRow.animateTo(to, duration: AppMotion.chordTable, curve: Curves.easeOutCubic);
    } else {
      _topRow.value = to;
    }
  }

  late double _followedTopRow = _topRow.value;

  void _follow() {
    final isLookingAhead = _look.place.value != null && !_look.isGoingBack;
    if (isLookingAhead || !_scroll.hasClients) return;
    _isOwnMove = true;
    _scroll.jumpTo(min(_look.shownPlace, _scroll.position.maxScrollExtent));
    _isOwnMove = false;
  }

  bool _onScroll(ScrollNotification notification) {
    if (!_isOwnMove) {
      switch (notification) {
        case ScrollStartNotification():
          _look.hold();
        case ScrollUpdateNotification():
          _look.moveTo(notification.metrics.pixels);
        case ScrollEndNotification():
          _isAway ? _look.release() : _look.goBack();
      }
    }
    // It scrolls on its own: a drag here never pulls Now playing down.
    return true;
  }

  bool get _isAway => (_look.shownPlace - _look.nowPlace()).abs() > _awayFrom;

  void _jumpTo(int box) {
    final item = _timeline.items[_chordOfBox[box]];
    _look.goBack();
    // The first box stands for the chord's real start, which can be between two beats.
    if (box == item.firstBox) {
      _song.jumpTo(item);
    } else {
      _song.jumpToPosition(_timeline.timeOfBeat(box));
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: AppLocalizations.of(context).chordsAllBeats,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: LayoutBuilder(
              builder: (context, constraints) => ListView.builder(
                controller: _scroll,
                physics: const ClampingScrollPhysics(),
                // Also the last row can be the second one.
                // The outer boxes line up with the band: the gap beside them is outside of it.
                padding: EdgeInsets.only(
                  left: max(0, widget.side.left - ChordTableSizes.gap / 2),
                  right: max(0, widget.side.right - ChordTableSizes.gap / 2),
                  bottom: max(0, constraints.maxHeight - 2 * _rowStep),
                ),
                itemExtent: _rowStep,
                itemCount: (_chordOfBox.length / widget.sizes.columns).ceil(),
                itemBuilder: (context, row) => ValueListenableBuilder<int>(
                  valueListenable: _box,
                  builder: (context, now, _) => _row(row, now),
                ),
              ),
            ),
          ),
          _nowButton(),
        ],
      ),
    ),
  );

  Widget _row(int row, int boxNow) {
    final columns = widget.sizes.columns;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var box = row * columns; box < (row + 1) * columns; box++)
          Expanded(
            child: box >= _chordOfBox.length
                ? const SizedBox.shrink()
                : ChordBeatBox(
                    chords: widget.chords,
                    chordIndex: _chordOfBox[box],
                    box: box,
                    isRowStart: box == row * columns,
                    isNow: box == boxNow,
                    isChordNow: _chordOfBox[box] == _chordOfBox[boxNow],
                    nameSize: widget.sizes.nameSize,
                    numeralSize: widget.sizes.numeralSize,
                    onTap: () => _jumpTo(box),
                  ),
          ),
      ],
    );
  }

  /// −1: the song is further up, 1: further down, 0: it shows.
  int get _nowDirection => _look.place.value == null || _look.isGoingBack || !_isAway
      ? 0
      : (_look.nowPlace() - _look.shownPlace).sign.toInt();

  Widget _nowButton() => Positioned(
    right: widget.side.right,
    bottom: _buttonBottom,
    child: BuildOnChange(
      listenable: _movement,
      valueOf: () => _nowDirection,
      builder: (context, direction) => direction == 0
          ? const SizedBox.shrink()
          : ChordsNowButton(
              icon: direction < 0 ? AppIcons.arrowUpward : AppIcons.arrowDownward,
              onPressed: _look.goBack,
            ),
    ),
  );
}
