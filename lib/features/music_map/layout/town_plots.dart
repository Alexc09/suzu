import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../../../data/music_map/map_kind.dart';
import 'town_tuning.dart';

/// The size of a sign, and of the room for the numbers of a walk straight above it.
typedef SignRoom = ({Size board, Size numbers});

/// What the layout must know of one neighbourhood. The words are measured before it.
class PlotOrder {
  const PlotOrder({
    required this.kind,
    required this.songs,
    required this.sign,
    this.numbers = Size.zero,
  });

  final MapKind kind;
  final int songs;

  /// The size of its sign.
  final Size sign;

  /// The room for the numbers of a walk, straight above the sign.
  final Size numbers;
}

/// The ground of one neighbourhood: its patch, and its sign over the lower part of the patch.
class TownPlot {
  const TownPlot({
    required this.kind,
    required this.centre,
    required this.reach,
    required this.sign,
    required this.numbers,
  });

  final MapKind kind;

  /// The middle of the patch.
  final Offset centre;

  /// Half the width of the patch where its uneven edge goes out furthest.
  final double reach;
  final Rect sign;
  final Rect numbers;
}

class TownPlots {
  const TownPlots({required this.plots, required this.height});

  final List<TownPlot> plots;

  /// The room on the screen, or more where the plots need it.
  final double height;
}

/// Gives every neighbourhood its own ground on a page of [width]: no sign lies over another patch
/// and nothing touches. [room] is the height the screen has. The order of [orders] does not matter.
/// A sign must be narrower than the page less its edges.
TownPlots layoutPlots({
  required List<PlotOrder> orders,
  required double width,
  required double room,
  PlotTuning tuning = const PlotTuning(),
}) {
  final sorted = [
    for (final order in orders)
      if (order.songs > 0) order,
  ]..sort((a, b) => a.kind.compareTo(b.kind));
  if (sorted.isEmpty || width <= 0) return TownPlots(plots: const [], height: room);
  return _Town(sorted, width, room, tuning).layout(room);
}

/// A box beside the middle of its patch: half its width, and its top and bottom.
class _Box {
  const _Box(this.half, this.top, this.bottom);

  final double half;
  final double top;
  final double bottom;
}

/// A patch with its sign, moved as one. Heights are stretched so that the patch is a circle.
class _Plot {
  _Plot(this.order, this.ownShare) : home = homeOf(order.kind);

  final PlotOrder order;
  final double ownShare;

  /// False while the plots look for their neighbours: then all count as the same.
  bool hasOwnSize = false;

  /// Where it would like to be, as shares of the width and height.
  final ({double x, double y}) home;
  double x = 0;
  double y = 0;
  double radius = 0;

  /// The sign, and the room over it if there is any.
  List<_Box> boxes = const [];
  double half = 0;
  double top = 0;
  double bottom = 0;

  void resize(double scale, double flat, PlotTuning tuning) {
    radius = math.max(tuning.leastReach, scale * (hasOwnSize ? ownShare : tuning.evenShare));
    final sign = order.sign;
    final signTop =
        [
          tuning.signMiddle * radius * flat - sign.height / 2,
          tuning.signTop * radius * flat,
          if (hasOwnSize && order.songs <= tuning.fewSongs)
            tuning.fewSongsSignTop * radius * flat + tuning.fewSongsSignGap,
        ].reduce(math.max) /
        flat;
    final numbersTop = signTop - order.numbers.height / flat;
    boxes = [
      _Box(sign.width / 2, signTop, signTop + sign.height / flat),
      if (!order.numbers.isEmpty) _Box(order.numbers.width / 2, numbersTop, signTop),
    ];
    half = boxes.fold(radius, (most, box) => math.max(most, box.half));
    top = math.min(-radius, numbersTop);
    bottom = math.max(radius, boxes.first.bottom);
  }
}

class _Town {
  _Town(List<PlotOrder> orders, this.width, double room, this.tuning)
    : flat = const TownTuning().patchHeight,
      room = room / const TownTuning().patchHeight {
    final most = orders.fold(1, (m, order) => math.max(m, order.songs));
    plots = [
      for (final order in orders)
        _Plot(order, math.max(tuning.smallestShare, _share(order.songs / most))),
    ];
  }

  final double width;
  final double room;
  final double flat;
  final PlotTuning tuning;
  late final List<_Plot> plots;

  double _share(double songShare) =>
      (math.sqrt(songShare) / tuning.sizeStep - 1e-9).ceil() * tuning.sizeStep;

  /// [least] is the room again, as it came in.
  TownPlots layout(double least) {
    // First as if all had the same songs: who stands beside whom never depends on the songs, so one
    // song more moves no plot to another part of the town.
    final downwards = _chooseNeighbours();
    for (final p in plots) {
      p.hasOwnSize = true;
    }
    _growToRoom(downwards);
    final low = _lowest() + _edge;
    if (low <= room) _useRoom(downwards);
    return TownPlots(
      plots: [for (final p in plots) _result(p)],
      height: low <= room ? least : low * flat,
    );
  }

  double get _edge => tuning.edge / flat;

  double get _largestScale =>
      math.max(tuning.leastScale, math.min(width, room * flat) * tuning.largestReach);

  double _lowest() => plots.fold(0, (low, p) => math.max(low, p.y + p.bottom));

  void _resize(double scale) {
    for (final p in plots) {
      p.resize(scale, flat, tuning);
      p.x = _within(p, p.x);
    }
  }

  double _within(_Plot p, double x) {
    final least = tuning.edge + p.half;
    return least * 2 > width ? width / 2 : x.clamp(least, width - least);
  }

  /// Gives each plot its place across the page, with patches as big as fit in the room, and returns
  /// the plots in the order they were put down.
  List<_Plot> _chooseNeighbours() {
    var scale = _largestScale;
    _resize(scale);
    var best = _fillIn(tuning.homePulls.first);
    while (_lowest() + _edge > room && scale > tuning.leastScale) {
      scale = math.max(tuning.leastScale, scale * tuning.shrink);
      _resize(scale);
      best = _fillIn(tuning.homePulls.first);
    }
    var bestLow = _lowest();
    var bestX = [for (final p in plots) p.x];
    for (final pull in tuning.homePulls.skip(1)) {
      final order = _fillIn(pull);
      final low = _lowest();
      if (low >= bestLow) continue;
      (best, bestLow, bestX) = (order, low, [for (final p in plots) p.x]);
    }
    for (final (i, p) in plots.indexed) {
      p.x = bestX[i];
    }
    return best;
  }

  /// Puts the plots down one by one from the top, each where it can stand highest without going far
  /// from its home; [pull] is how much a way across the page counts against a way down.
  List<_Plot> _fillIn(double pull) {
    final waiting = [...plots]..sort((a, b) => a.home.y.compareTo(b.home.y));
    final placed = <_Plot>[];
    while (waiting.isNotEmpty) {
      late _Plot next;
      var nextX = 0.0;
      var nextY = 0.0;
      var least = double.infinity;
      for (var i = 0; i < math.min(tuning.choices, waiting.length); i++) {
        final p = waiting[i];
        final home = _within(p, p.home.x * width);
        for (var step = -1; step <= tuning.stepsAcross; step++) {
          final x = step < 0 ? home : _within(p, width * step / tuning.stepsAcross);
          final fixedCost = p.top + (x - home).abs() * pull + i * tuning.turnCost;
          final y = _highest(p, x, placed, placed.length, enough: least - fixedCost);
          if (y + fixedCost >= least) continue;
          (least, next, nextX, nextY) = (y + fixedCost, p, x, y);
        }
      }
      next.x = nextX;
      next.y = nextY;
      waiting.remove(next);
      placed.add(next);
    }
    return placed;
  }

  /// The highest place for [p] at [x] that is under all of the first [count] of [above] it would
  /// touch. It stops looking at [enough].
  double _highest(
    _Plot p,
    double x,
    List<_Plot> above,
    int count, {
    double enough = double.infinity,
  }) {
    var y = _edge - p.top;
    // The last ones stand lowest: they mostly decide.
    for (var i = count - 1; i >= 0 && y < enough; i--) {
      final other = above[i];
      if (other.y + other.bottom + tuning.gap - p.top <= y) continue;
      y = math.max(y, other.y + _down(other, p, (x - other.x).abs(), tuning));
    }
    return y;
  }

  /// The biggest patches with which the town fits in the room, or the least ones.
  void _growToRoom(List<_Plot> downwards) {
    final across = [for (final p in plots) p.x];
    bool fits(double scale) {
      for (final (i, p) in plots.indexed) {
        p.x = across[i];
      }
      _resize(scale);
      for (final (i, p) in downwards.indexed) {
        p.y = _highest(p, p.x, downwards, i);
      }
      return _lowest() + _edge <= room;
    }

    var small = tuning.leastScale;
    var big = _largestScale;
    if (fits(big)) return;
    for (var i = 0; i < tuning.sizeTries; i++) {
      final middle = (small + big) / 2;
      fits(middle) ? small = middle : big = middle;
    }
    fits(small);
  }

  /// Spreads the plots over the room that is left, and puts the town in the middle of it. A plot
  /// never moves less than one above it, so nothing can touch.
  void _useRoom(List<_Plot> downwards) {
    final first = downwards.first.y;
    final way = plots.map((p) => p.y).reduce(math.max) - first;
    final spread = math.min(room - _edge - _lowest(), way * tuning.largestSpread);
    var part = 0.0;
    if (way > 0) {
      for (final p in downwards) {
        part = math.max(part, (p.y - first) / way);
        p.y += spread * part;
      }
    }
    final left = plots.map((p) => p.x - p.half).reduce(math.min);
    final right = plots.map((p) => p.x + p.half).reduce(math.max);
    final top = plots.map((p) => p.y + p.top).reduce(math.min);
    final down = (room - top - _lowest()) / 2;
    for (final p in plots) {
      p.x += (width - left - right) / 2;
      p.y += down;
    }
  }

  TownPlot _result(_Plot p) {
    Rect at(_Box box) => Rect.fromLTRB(
      p.x - box.half,
      (p.y + box.top) * flat,
      p.x + box.half,
      (p.y + box.bottom) * flat,
    );
    final sign = at(p.boxes.first);
    return TownPlot(
      kind: p.order.kind,
      centre: Offset(p.x, p.y * flat),
      reach: p.radius,
      sign: sign,
      numbers: p.boxes.length > 1 ? at(p.boxes.last) : sign.topCenter & Size.zero,
    );
  }
}

/// How far the middle of [q] must be under that of [p] when it is [dx] beside it. Where the two
/// only just pass each other this fades out over a short way, so a patch that grows a little never
/// sends its neighbour down by a whole plot.
double _down(_Plot p, _Plot q, double dx, PlotTuning tuning) {
  final gap = tuning.gap;
  var down = _under(p.radius + q.radius + gap, dx, tuning.patchFade);
  for (final box in p.boxes) {
    down = math.max(down, box.bottom + _under(q.radius + gap, dx - box.half, tuning.patchFade));
    for (final other in q.boxes) {
      final past = math.max(0.0, dx - box.half - other.half - gap);
      down = math.max(down, box.bottom - other.top + gap - past * tuning.signFade);
    }
  }
  for (final box in q.boxes) {
    down = math.max(down, _under(p.radius + gap, dx - box.half, tuning.patchFade) - box.top);
  }
  return down;
}

/// How far under the middle of a circle something must be that lies [aside] of it; less than nothing
/// when it passes beside it.
double _under(double radius, double aside, double fade) {
  if (aside <= 0) return radius;
  return aside < radius ? math.sqrt(radius * radius - aside * aside) : (radius - aside) * fade;
}

/// The numbers of the plots, in dp; a "share" is a part of the length named.
class PlotTuning {
  const PlotTuning({
    this.edge = 8,
    this.gap = 8,
    this.sizeStep = 0.1,
    this.evenShare = 0.7,
    this.smallestShare = 0.4,
    this.leastReach = 26,
    this.leastScale = 62,
    this.largestReach = 0.27,
    this.signMiddle = 0.67,
    this.signTop = 0.12,
    this.fewSongs = 2,
    this.fewSongsSignTop = 0.26,
    this.fewSongsSignGap = 3,
    this.patchFade = 3,
    this.signFade = 12,
    this.homePulls = const [0.25, 0.12, 0.4],
    this.choices = 4,
    this.turnCost = 8,
    this.stepsAcross = 14,
    this.shrink = 0.86,
    this.sizeTries = 8,
    this.largestSpread = 0.6,
  });

  /// Free edge of the page.
  final double edge;

  /// Free ground between two plots.
  final double gap;

  /// Patch sizes go up in these steps, so a new song mostly changes no size and so no place.
  final double sizeStep;

  /// The share all patches count as while the plots look for their neighbours.
  final double evenShare;

  /// The smallest patch, as a share of the biggest, and in dp.
  final double smallestShare;
  final double leastReach;

  /// The biggest patch of a full town, and of an empty one as a share of the page.
  final double leastScale;
  final double largestReach;

  /// Where the sign goes, from the middle of the patch down, as shares of half its height: the
  /// sign's middle, but its top never higher than [signTop]. With [fewSongs] or fewer the houses
  /// stand lower, and so does the sign, by [fewSongsSignGap] dp more.
  final double signMiddle;
  final double signTop;
  final int fewSongs;
  final double fewSongsSignTop;
  final double fewSongsSignGap;

  /// How fast a plot stops holding down one that passes beside it, in dp down per dp aside.
  final double patchFade;
  final double signFade;

  /// How much a way across the page counts against a way down when a plot looks for its place. The
  /// town is made with each of them, and the lowest one stays.
  final List<double> homePulls;

  /// How many of the next plots may be put down first, and what each turn waited costs, in dp.
  final int choices;
  final double turnCost;

  /// Places across the page a plot tries, beside its home.
  final int stepsAcross;

  /// Patches shrink by this until the town fits, and then find their size in so many halvings.
  final double shrink;
  final int sizeTries;

  /// How much further apart the plots may stand to use the room, as a share of the way they cover.
  final double largestSpread;
}
