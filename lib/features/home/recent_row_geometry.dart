import 'dart:math' as math;

/// Where one card of the row sits: its left edge and width, inside the row's margins.
typedef CardBox = ({double left, double width});

/// Sizes and places of the "Recently played" cards (design "Glide", tonal-recent.js).
///
/// One number drives everything: the finger travel `x` in dp. Card i is in front at `stops[i]`.
/// The same place counted in cards is `p` (2.5 = half-way from card 2 to card 3).
class RecentRowGeometry {
  /// [rowWidth] is the width inside the page margins. [isPlain]: Android's "Remove animations"
  /// is on, so the cards keep one size and the row only slides.
  RecentRowGeometry({required this.rowWidth, required this.cardCount, required this.isPlain})
    : assert(cardCount > 0, 'An empty row has no geometry.') {
    stops = isPlain ? _plainStops() : _glideStops();
  }

  final double rowWidth;
  final int cardCount;
  final bool isPlain;

  /// The finger travel at which each card is in front.
  late final List<double> stops;

  static const double sideMargin = 16;
  static const double gap = 8;
  static const double smallWidth = 44;
  static const double _mediumShare = 0.28;

  /// Over the last two cards the incoming card moves less; a step is never shorter than this
  /// share of a normal one, or one flick there would pass two cards.
  static const double _shortestStepShare = 0.75;

  late final double mediumWidth = (rowWidth * _mediumShare).roundToDouble();

  /// The card in front. With one or two songs it takes the room of the missing cards.
  late final double largeWidth = switch (cardCount) {
    1 => rowWidth,
    2 => rowWidth - mediumWidth - gap,
    _ => rowWidth - mediumWidth - smallWidth - 2 * gap,
  };

  double get end => stops.last;

  List<double> _glideStops() {
    final shortestStep = cardCount > 2 ? _shortestStepShare * (largeWidth + gap) : 0.0;
    final result = [0.0];
    for (var i = 1; i < cardCount; i++) {
      final step = _restingBox(i - 1, i).left - _restingBox(i, i).left;
      result.add(result.last + math.max(step, shortestStep));
    }
    return result;
  }

  List<double> _plainStops() {
    final step = largeWidth + gap;
    final last = math.max(0.0, cardCount * step - gap - rowWidth);
    return [for (var i = 0; i < cardCount; i++) math.min(i * step, last)];
  }

  /// The box of card [index] while card [front] is in front: large, medium, small; then small,
  /// large, medium on the second-last card and small, medium, large on the last, so the row is
  /// always full.
  CardBox _restingBox(int front, int index) {
    const s = smallWidth;
    final m = mediumWidth;
    final l = largeWidth;
    final Map<int, CardBox> places;
    if (front == 0) {
      places = {
        0: (left: 0, width: l),
        1: (left: l + gap, width: m),
        2: (left: l + m + 2 * gap, width: s),
      };
    } else if (front == cardCount - 1) {
      places = cardCount == 2
          ? {-1: (left: 0, width: m), 0: (left: m + gap, width: l)}
          : {
              -2: (left: 0, width: s),
              -1: (left: s + gap, width: m),
              0: (left: s + m + 2 * gap, width: l),
            };
    } else if (front == cardCount - 2) {
      places = {
        -1: (left: 0, width: s),
        0: (left: s + gap, width: l),
        1: (left: s + l + 2 * gap, width: m),
      };
    } else {
      places = {
        0: (left: 0, width: l),
        1: (left: l + gap, width: m),
        2: (left: l + m + 2 * gap, width: s),
      };
    }
    final offset = index - front;
    final place = places[offset];
    if (place != null) return place;
    // Out of view: small cards lined up just past the screen's edges.
    final first = places.keys.reduce(math.min);
    final last = places.keys.reduce(math.max);
    return offset < first
        ? (left: -(s + gap + sideMargin) + (offset - first + 1) * (s + gap), width: s)
        : (left: rowWidth + sideMargin + gap + (offset - last - 1) * (s + gap), width: s);
  }

  /// The box of card [index] at place [p] (in cards): boxes move in a straight line between two
  /// cards.
  CardBox boxAt(double p, int index) {
    final from = p.floor().clamp(0, cardCount - 1);
    final part = p - from;
    if (isPlain) {
      return (left: index * (largeWidth + gap) - travelAt(p), width: largeWidth);
    }
    final a = _restingBox(from, index);
    final b = _restingBox(math.min(from + 1, cardCount - 1), index);
    return (
      left: a.left + (b.left - a.left) * part,
      width: a.width + (b.width - a.width) * part,
    );
  }

  /// Finger travel → cards.
  double cardsAt(double travel) {
    if (travel <= 0 || cardCount < 2) return 0;
    if (travel >= end) return cardCount - 1;
    var i = 1;
    while (stops[i] <= travel) {
      i++;
    }
    return i - 1 + (travel - stops[i - 1]) / (stops[i] - stops[i - 1]);
  }

  /// Cards → finger travel.
  double travelAt(double p) {
    final from = p.floor().clamp(0, cardCount - 1);
    final to = math.min(from + 1, cardCount - 1);
    return stops[from] + (stops[to] - stops[from]) * (p - from).clamp(0.0, 1.0);
  }
}
