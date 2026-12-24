import 'dart:math';

import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../data/chords/chord_shapes.dart';
import '../../../data/chords/chord_timeline.dart';
import 'build_on_change.dart';
import 'chord_card.dart';
import 'chord_moment.dart';
import 'chords_frame.dart';
import 'chords_note.dart';
import 'chords_now_button.dart';
import 'look_ahead.dart';
import 'shown_chords.dart';
import 'song_follower.dart';

/// The style "Cards" (tonal-chords-cards.js): the fingerings side by side, the chord playing now as
/// the large card at the left.
class ChordCardsView extends StatelessWidget {
  const ChordCardsView({super.key, required this.chords, required this.song});

  final ShownChords chords;
  final SongFollower song;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room = ChordsRoom.of(context, constraints.maxHeight);
      final isPiano = chords.instrument == ChordInstrument.piano;
      return ChordsFrame(
        room: room,
        minAreaHeight: switch (room) {
          ChordsRoom.normal || ChordsRoom.low => 236,
          ChordsRoom.largeText => isPiano ? 400 : 380,
          ChordsRoom.landscape => ChordsNote.isLargeText(context) ? 250 : 180,
          ChordsRoom.lowestLandscape => 140,
        },
        area: _CardRow(chords: chords, song: song, room: room),
      );
    },
  );
}

/// How wide the large card is, as a share of the view, and how large the others are drawn.
enum _CardSizes {
  neck(large: 0.55, small: 0.58),
  piano(large: 0.84, small: 0.58),
  landscape(large: 0.32, small: 0.7),
  landscapePiano(large: 0.42, small: 0.6);

  const _CardSizes({required this.large, required this.small});

  final double large;
  final double small;
}

/// Every card has the size of the large one and is drawn smaller, so nothing is laid out while the
/// row moves. Only the cards in sight are built. A sideways drag looks ahead, card by card, and does
/// not move the song.
class _CardRow extends StatefulWidget {
  const _CardRow({required this.chords, required this.song, required this.room});

  final ShownChords chords;
  final SongFollower song;
  final ChordsRoom room;

  @override
  State<_CardRow> createState() => _CardRowState();
}

class _CardRowState extends State<_CardRow> with TickerProviderStateMixin {
  static const double _gap = 10;

  /// A longer way (the seek bar) is a jump.
  static const int _mostCardsToGlide = 3;

  /// A drag that ends faster than this (px a second) goes on to the next card, or further.
  static const double _flickSpeed = 400;
  static const double _flickSeconds = 0.12;
  static const double _buttonBottom = 8;

  SongFollower get _song => widget.song;
  ChordTimeline get _timeline => widget.chords.timeline;

  late int _index = _song.chordIndex.value;

  /// The card at the left; between two cards while the row moves.
  late final AnimationController _row = AnimationController.unbounded(
    vsync: this,
    value: _index.toDouble(),
  );
  late final LookAhead _look = LookAhead(
    vsync: this,
    isPlaying: _song.isPlaying,
    nowPlace: () => _row.value,
    lastPlace: () => _lastCard.toDouble(),
    isMotionReduced: () => AppMotion.isReduced(context),
  );
  late final Listenable _movement = Listenable.merge([_row, _look.place]);

  /// The silence at the end has a card only once it is there.
  int get _lastCard {
    final last = _timeline.items.length - 1;
    return _timeline.items[last].isNoChord && _index < last ? last - 1 : last;
  }

  @override
  void initState() {
    super.initState();
    _song.chordIndex.addListener(_onChord);
    if (_song.takeLookedAtBefore() case final before?) {
      _look.startAt(min(_timeline.indexAt(before), _lastCard).toDouble());
    }
    _song.lookedAt = () => _look.place.value == null || _look.isGoingBack
        ? null
        : _timeline.items[_look.shownPlace.round().clamp(0, _lastCard)].chord.start;
  }

  @override
  void dispose() {
    _song.chordIndex.removeListener(_onChord);
    _look.dispose();
    _row.dispose();
    super.dispose();
  }

  void _onChord() {
    final from = _index;
    final to = _song.chordIndex.value;
    setState(() => _index = to);
    // The piano's card stays and becomes the next chord; only its keys change.
    final glides =
        !_isPiano &&
        _look.place.value == null &&
        (to - from).abs() <= _mostCardsToGlide &&
        isCalmChange(_timeline.items[from], _timeline.items[to]) &&
        !AppMotion.isReduced(context);
    if (glides) {
      _row.animateTo(to.toDouble(), duration: AppMotion.chordCards, curve: Curves.easeOutCubic);
    } else {
      _row.value = to.toDouble();
    }
  }

  void _onDragEnd(double speed, double cardStep) {
    final place = _look.shownPlace;
    final isFlick = speed.abs() > _flickSpeed;
    final carried = isFlick ? place - speed * _flickSeconds / cardStep - speed.sign / 2 : place;
    final target = carried.round().clamp(0, _lastCard);
    if (target == _index) {
      _look.goBack();
    } else {
      _look.releaseTo(
        target.toDouble(),
        duration: AppMotion.chordCards,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _jumpTo(TimelineChord item) {
    _look.goBack();
    _song.jumpTo(item);
  }

  bool get _isPiano => widget.chords.instrument == ChordInstrument.piano;

  _CardSizes get _sizes => widget.room.isSideways
      ? (_isPiano ? _CardSizes.landscapePiano : _CardSizes.landscape)
      : (_isPiano ? _CardSizes.piano : _CardSizes.neck);

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: AppLocalizations.of(context).chordsSideBySide,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final cardStep = width * _sizes.large + _gap;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragStart: (_) => _look.hold(),
            onHorizontalDragUpdate: (details) =>
                _look.moveTo(_look.shownPlace - details.delta.dx / cardStep),
            onHorizontalDragEnd: (details) =>
                _onDragEnd(details.velocity.pixelsPerSecond.dx, cardStep),
            child: ClipRect(
              child: Stack(fit: StackFit.expand, children: [_cards(width), _nowButton()]),
            ),
          );
        },
      ),
    ),
  );

  Widget _cards(double width) {
    final cardWidth = width * _sizes.large;
    final smallStep = cardWidth * _sizes.small + _gap;
    final inSight = 2 + ((width - cardWidth) / smallStep).ceil();
    return BuildOnChange(
      listenable: _movement,
      valueOf: () => _look.shownPlace.floor(),
      builder: (context, first) => Stack(
        fit: StackFit.expand,
        children: [
          for (var card = max(0, first); card <= min(_lastCard, first + inSight); card++)
            Positioned(
              // The piano's card of the chord now is the same card at every change.
              key: _isPiano && card == _index ? const ValueKey('now') : ValueKey(card),
              left: 0,
              top: 0,
              bottom: 0,
              width: cardWidth,
              child: _placed(
                card,
                cardWidth: cardWidth,
                smallStep: smallStep,
                child: RepaintBoundary(
                  child: ChordCard(
                    moment: ChordMoment(chords: widget.chords, song: _song, index: card),
                    isNow: card == _index,
                    room: widget.room,
                    drawnScale: card == _index ? 1 : _sizes.small,
                    onTap: () => _jumpTo(_timeline.items[card]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _placed(
    int card, {
    required double cardWidth,
    required double smallStep,
    required Widget child,
  }) {
    final side = widget.room.isSideways ? AppSpacing.xl : AppSpacing.listSide;
    return AnimatedBuilder(
      animation: _movement,
      builder: (context, child) {
        final away = card - _look.shownPlace;
        final x = away <= 1 ? away * (cardWidth + _gap) : cardWidth + _gap + (away - 1) * smallStep;
        final scale = 1 - (1 - _sizes.small) * away.clamp(0, 1);
        return Transform.translate(
          offset: Offset(side + x, 0),
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.centerLeft,
            child: Opacity(opacity: (1 + away).clamp(0, 1), child: child),
          ),
        );
      },
      child: child,
    );
  }

  /// −1: the song is further left, 1: further right, 0: it shows.
  int get _nowDirection =>
      _look.place.value == null || _look.isGoingBack ? 0 : (_index - _look.shownPlace.round()).sign;

  Widget _nowButton() => Positioned(
    right: widget.room.isSideways ? AppSpacing.xl : AppSpacing.listSide,
    bottom: _buttonBottom,
    child: BuildOnChange(
      listenable: _movement,
      valueOf: () => _nowDirection,
      builder: (context, direction) => direction == 0
          ? const SizedBox.shrink()
          : ChordsNowButton(
              icon: direction < 0 ? AppIcons.arrowBack : AppIcons.arrowForward,
              onPressed: _look.goBack,
            ),
    ),
  );
}
