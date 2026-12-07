import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import 'stats_listening_cards.dart';
import 'stats_view_model.dart';

/// The [ListeningCardRow] of a page, told how much of the screen is free below what is above it.
class ListeningCardsSliver extends StatefulWidget {
  const ListeningCardsSliver({super.key, required this.listening});

  final StatsListening listening;

  @override
  State<ListeningCardsSliver> createState() => _ListeningCardsSliverState();
}

class _ListeningCardsSliverState extends State<ListeningCardsSliver> {
  /// Kept while nothing but the scroll position changes: the builder runs on every scroll frame.
  ListeningCardRow? _row;

  @override
  Widget build(BuildContext context) {
    final underBars = MediaQuery.paddingOf(context).bottom;
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final room =
            constraints.viewportMainAxisExtent - constraints.precedingScrollExtent - underBars;
        var row = _row;
        if (row == null || row.room != room || row.listening != widget.listening) {
          row = _row = ListeningCardRow(listening: widget.listening, room: room);
        }
        return SliverToBoxAdapter(child: row);
      },
    );
  }
}

/// Stats › Listening (design "Cards", tonal-stats): one chart per card, swipe to the next, with a
/// dot per card below.
class ListeningCardRow extends StatefulWidget {
  const ListeningCardRow({super.key, required this.listening, required this.room});

  final StatsListening listening;

  /// The height the cards and their dots can take and still all be in view before a scroll.
  final double room;

  @override
  State<ListeningCardRow> createState() => _ListeningCardRowState();
}

class _ListeningCardRowState extends State<ListeningCardRow> {
  static const double _gap = 10;

  /// The next card shows this much behind the gap and the page margin.
  static const double _peek = 26;

  /// A card is never wider than this, so a wide screen shows several.
  static const double _widestCard = 400;

  static const double _cardHeight = 500;

  /// On a low screen the cards give way to keep the dots in view, but never below this. If that
  /// is not enough, they keep their full height and the page scrolls.
  static const double _lowestCardHeight = 340;

  /// Added at 200% text: the sentence under a chart then takes up to five lines.
  static const double _extraHeightAtDoubleText = 340;

  /// A chart starts moving once this share of its card is on screen.
  static const double _seenShare = 0.35;

  static const Duration _moveDuration = Duration(milliseconds: 360);

  final ScrollController _scroll = ScrollController();
  int _current = 0;
  final Set<int> _seen = {0};

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrolled(double step, int cardCount, double viewWidth) {
    final position = _scroll.position;
    final isAtEnd = position.pixels >= position.maxScrollExtent - 2;
    final current = isAtEnd
        ? cardCount - 1
        : (position.pixels / step).round().clamp(0, cardCount - 1);
    final cardWidth = step - _gap;
    final nowSeen = [
      for (var i = 0; i < cardCount; i++)
        if (_shownWidth(AppSpacing.listSide + i * step - position.pixels, cardWidth, viewWidth) >=
            _seenShare * cardWidth)
          i,
    ];
    if (current == _current && _seen.containsAll(nowSeen)) return;
    setState(() {
      _current = current;
      _seen.addAll(nowSeen);
    });
  }

  static double _shownWidth(double left, double width, double viewWidth) =>
      math.min(left + width, viewWidth) - math.max(left, 0);

  void _goTo(int card, double step) {
    final target = math.min(card * step, _scroll.position.maxScrollExtent);
    if (AppMotion.isReduced(context)) {
      _scroll.jumpTo(target);
    } else {
      _scroll.animateTo(target, duration: _moveDuration, curve: Curves.easeInOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    const measure = 16.0;
    final textScale = MediaQuery.textScalerOf(context).scale(measure) / measure;
    final extraHeight = math.max(0, textScale - 1) * _extraHeightAtDoubleText;
    final fullHeight = _cardHeight + extraHeight;
    final roomForCard = widget.room - _Dots.heightInView;
    final height = roomForCard < _lowestCardHeight + extraHeight
        ? fullHeight
        : math.min(fullHeight, roomForCard);
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewWidth = constraints.maxWidth;
        final cardWidth = math.min(viewWidth - AppSpacing.listSide - _gap - _peek, _widestCard);
        final step = cardWidth + _gap;
        // On a wide screen several cards are on screen at once; each of them starts moving.
        _seen.addAll([
          for (var i = 1; AppSpacing.listSide + i * step + _seenShare * cardWidth <= viewWidth; i++)
            i,
        ]);
        final cards = listeningCards(context, widget.listening);
        return Column(
          children: [
            NotificationListener<ScrollUpdateNotification>(
              onNotification: (_) {
                _scrolled(step, cards.length, viewWidth);
                return false;
              },
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: _CardSnapPhysics(step: step),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
                child: Row(
                  spacing: _gap,
                  children: [
                    for (final (i, card) in cards.indexed)
                      SizedBox(
                        width: cardWidth,
                        height: height,
                        child: ListeningCard(content: card, isSeen: _seen.contains(i)),
                      ),
                  ],
                ),
              ),
            ),
            _Dots(count: cards.length, current: _current, onTap: (card) => _goTo(card, step)),
          ],
        );
      },
    );
  }
}

/// Stops on a card, and passes one card at most per swipe.
class _CardSnapPhysics extends ScrollPhysics {
  const _CardSnapPhysics({required this.step, super.parent});

  final double step;

  @override
  _CardSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _CardSnapPhysics(step: step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final isPastEnd =
        (velocity <= 0 && position.pixels <= position.minScrollExtent) ||
        (velocity >= 0 && position.pixels >= position.maxScrollExtent);
    if (isPastEnd) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    var card = position.pixels / step;
    if (velocity < -tolerance.velocity) card -= 0.5;
    if (velocity > tolerance.velocity) card += 0.5;
    final target = (card.roundToDouble() * step).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tolerance);
  }

  @override
  bool get allowImplicitScrolling => false;
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current, required this.onTap});

  final int count;
  final int current;
  final ValueChanged<int> onTap;

  static const double _touchSize = 44;
  static const double _gapAbove = 4;
  static const double heightInView = _gapAbove + _touchSize;
  static const double _dot = 8;
  static const double _currentWidth = 24;
  static const Duration _change = Duration(milliseconds: 240);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(top: _gapAbove, bottom: 8),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: l10n.statsChooseCard,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++)
              Semantics(
                button: true,
                selected: i == current,
                label: l10n.statsCardOf(i + 1, count),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(i),
                  child: SizedBox.square(
                    dimension: _touchSize,
                    child: Center(
                      child: AnimatedContainer(
                        duration: AppMotion.isReduced(context) ? Duration.zero : _change,
                        curve: AppMotion.standard.curve,
                        width: i == current ? _currentWidth : _dot,
                        height: _dot,
                        decoration: BoxDecoration(
                          color: i == current ? colors.primary : colors.onSurfaceVariant,
                          borderRadius: BorderRadius.circular(_dot / 2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
