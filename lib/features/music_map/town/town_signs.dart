import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import 'town_height.dart';
import 'town_scene.dart';

const _padding = EdgeInsets.fromLTRB(9, 3, 9, 4);
const _widest = 150.0;

/// A sign hangs this share of the patch's radius under its middle.
const _hangsUnderMiddle = 0.56;
const _pageEdge = 6.0;

/// Free room between two signs, and between a sign and the houses it must not cover.
const _gap = 3.0;

/// The room they are pushed to: more than [_gap], as pushing never ends exactly.
const _pushedGap = 5.0;

/// A neighbourhood with this many houses or fewer shows them all above its sign.
const _fewHouses = 2;

/// How much worse than a move down a move of the same length is: up, and to the side.
const _upCost = 1.2;
const _sidewaysCost = 1.5;

/// Rounds of pushing, and the part of the way back home that a sign takes in the first one; it takes
/// less and less, and none from half way on.
const _pushRounds = 400;
const _homePull = 0.1;
const _roundingError = 1e-6;
const _corner = Radius.circular(9);
const _edgeWidth = 1.5;
const _shadowDown = Offset(0, 2);
const _shadowBlur = 3.0;
const _shadowSpread = -2.0;

/// The board of the stop numbers sits on the sign's top edge, this far over it. Its own edge keeps it
/// apart from what is behind it.
const _numbersPadding = EdgeInsets.symmetric(horizontal: 6, vertical: 2.5);
const _numbersOverlap = 4.5;
const _numbersEdge = 2.0;
const _onWalkEdgeWidth = 2.0;

/// The words of one sign, such as "J-pop" and "127 songs", and the numbers of its stops on the walk
/// that shows, such as "2 · 4". Without [numbers] it is not on a walk.
typedef SignText = ({MapKind kind, String name, String songs, String? numbers});

/// One sign: where it hangs and its words.
class TownSign {
  TownSign._(this.kind, this.shade, this._name, this._songs, this._houses, this._room);

  final MapKind kind;

  /// As in [Neighbourhood.shade].
  final int shade;
  final TextPainter _name;
  final TextPainter? _songs;

  /// The houses this sign must not cover: all of its neighbourhood when there are only a few.
  final Rect? _houses;
  TextPainter? _numbers;

  /// The board with its numbers: no other sign comes in here.
  Rect _room;

  /// Null while the board is all of the room.
  Rect? _boardInRoom;

  Rect get board => _boardInRoom?.shift(_room.topLeft) ?? _room;
  bool get showsSongs => _songs != null;
  bool get isOnWalk => _numbers != null;

  /// The board of the numbers with its edge; null off the walk.
  Rect? get numbersBoard => switch (_numbers) {
    final numbers? => _numbersOver(board, numbers),
    null => null,
  };

  bool contains(Offset point) => board.contains(point) || (numbersBoard?.contains(point) ?? false);

  /// Puts [numbers] on the sign, which stays where it hangs but needs more room from now on.
  void _setNumbers(TextPainter numbers) {
    final board = this.board;
    _numbers = numbers;
    _room = board.expandToInclude(_numbersOver(board, numbers));
    _boardInRoom = board.shift(-_room.topLeft);
  }

  static Rect _numbersOver(Rect board, TextPainter numbers) {
    final size = _numbersPadding.inflateSize(numbers.size);
    final width = math.max(size.width, size.height);
    return Rect.fromLTWH(
      board.center.dx - width / 2,
      board.top + _numbersOverlap - size.height,
      width,
      size.height,
    ).inflate(_numbersEdge);
  }
}

/// Hangs the signs on their patches, inside a page of [width] and [height], in the order of [texts].
/// Where one would touch a sign that hangs already, it goes to the nearest free place: down, else up,
/// else to the side. When there is not room for all, they leave out their song counts.
///
/// Stop numbers come on signs that hang already, so that a new walk moves only those whose numbers
/// would touch something.
List<TownSign> layoutTownSigns({
  required TownScene scene,
  required List<SignText> texts,
  required double width,
  required double height,
  required TextStyle nameStyle,
  required TextStyle songsStyle,
  required TextStyle numbersStyle,
  required TextScaler textScaler,
}) {
  final scaler = textScaler.clamp(maxScaleFactor: largestSignScale);
  final byKind = {for (final n in scene.neighbourhoods) n.kind: n};
  final page = Rect.fromLTWH(_pageEdge, 0, math.max(0, width - _pageEdge * 2), height);
  final numbers = {
    for (final text in texts)
      if (text.numbers case final words?)
        text.kind: TextPainter(
          text: TextSpan(text: words, style: numbersStyle),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout(),
  };
  ({List<TownSign> signs, bool allFit}) hangAll(TextStyle? songsStyle) {
    final signs = [
      for (final text in texts)
        if (byKind[text.kind] case final at?)
          _hang(text, at, page.width, nameStyle, songsStyle, scaler),
    ];
    final allFit = _moveApart(signs, page);
    if (numbers.isEmpty) return (signs: signs, allFit: allFit);
    for (final sign in signs) {
      if (numbers[sign.kind] case final words?) sign._setNumbers(words);
    }
    return (signs: signs, allFit: _moveApart(signs, page));
  }

  final withSongs = hangAll(songsStyle);
  return withSongs.allFit ? withSongs.signs : hangAll(null).signs;
}

Rect _housesOf(Neighbourhood at) =>
    at.houses.map((house) => house.box).reduce((a, b) => a.expandToInclude(b));

TownSign _hang(
  SignText text,
  Neighbourhood at,
  double mostWidth,
  TextStyle nameStyle,
  TextStyle? songsStyle,
  TextScaler scaler,
) {
  final widest = math.min(scaler.scale(_widest), mostWidth) - _padding.horizontal;
  TextPainter words(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    textScaler: scaler,
    // Else a name on two lines takes the whole width.
    textWidthBasis: TextWidthBasis.longestLine,
  )..layout(maxWidth: math.max(0, widest));
  final name = words(text.name, nameStyle);
  final songs = songsStyle == null ? null : words(text.songs, songsStyle);
  final size = _padding.inflateSize(
    Size(math.max(name.width, songs?.width ?? 0), name.height + (songs?.height ?? 0)),
  );
  final place = at.place;
  final centre = place.centre + Offset(0, place.radius * _hangsUnderMiddle);
  final board = Rect.fromCenter(center: centre, width: size.width, height: size.height);
  final houses = at.houses.length <= _fewHouses ? _housesOf(at) : null;
  return TownSign._(text.kind, at.shade, name, songs, houses, board);
}

/// Moves [signs] apart inside [page]; false when there is not room for all.
bool _moveApart(List<TownSign> signs, Rect page) {
  _pushApart(signs, page);
  bool stays(TownSign sign) => !signs.any(
    (other) =>
        !identical(sign, other) &&
        _wayClear(sign._room, other._room, _gap, _sidewaysCost) != Offset.zero,
  );
  // Those that still touch look for a place between the others.
  final settled = signs.where(stays).toList();
  final waiting = signs.where((sign) => !settled.contains(sign)).toList();
  var allFit = true;
  for (final sign in waiting) {
    final taken = [for (final other in settled) other._room, ?sign._houses];
    final free = _nearestFree(sign._room, page, taken);
    allFit = allFit && free != null;
    sign._room = free ?? _within(sign._room, page);
    settled.add(sign);
  }
  return allFit;
}

/// Lets all signs that touch give way to each other, each by half, so that none ends up far from its
/// neighbourhood. In a crowd a few may still touch after this.
void _pushApart(List<TownSign> signs, Rect page) {
  final homes = [for (final sign in signs) sign._room];
  for (var round = 0; round < _pushRounds; round++) {
    final late = math.max(0.0, 2 * round / _pushRounds - 1);
    final homePull = _homePull * math.max(0, 1 - 2 * round / _pushRounds);
    // Signs that could not get clear up or down by now go to the side.
    final sidewaysCost = _sidewaysCost * (1 - late);
    for (final (i, sign) in signs.indexed) {
      sign._room = sign._room.shift((homes[i].center - sign._room.center) * homePull);
    }
    var pushed = false;
    for (final (i, sign) in signs.indexed) {
      for (final other in signs.skip(i + 1)) {
        final way = _wayClear(sign._room, other._room, _pushedGap, sidewaysCost);
        if (way == Offset.zero) continue;
        pushed = true;
        sign._room = sign._room.shift(-way / 2);
        other._room = other._room.shift(way / 2);
      }
      sign._room = _nearestFree(sign._room, page, [?sign._houses]) ?? _within(sign._room, page);
    }
    if (!pushed) return;
  }
}

/// The cheapest straight move that leaves [gap] between [a] and [b]; zero when it is.
Offset _wayClear(Rect a, Rect b, double gap, double sidewaysCost) {
  final way = b.center - a.center;
  final aside = (a.width + b.width) / 2 + gap - way.dx.abs();
  final down = (a.height + b.height) / 2 + gap - way.dy.abs();
  if (aside <= 0 || down <= 0) return Offset.zero;
  return aside * sidewaysCost < down
      ? Offset(way.dx < 0 ? -aside : aside, 0)
      : Offset(0, way.dy < 0 ? -down : down);
}

/// [board] moved into [page]; one that is too big sticks out at the right and the bottom.
Rect _within(Rect board, Rect page) => board.translate(
  math.max(page.left - board.left, math.min(0, page.right - board.right)),
  math.max(page.top - board.top, math.min(0, page.bottom - board.bottom)),
);

/// Where [board] is on [page] and clear of everything [taken], with the cheapest move; null when
/// there is no such place. The cheapest one always lies at its own spot or against an edge of the
/// page or of something taken.
Rect? _nearestFree(Rect board, Rect page, List<Rect> taken) {
  final wanted = _within(board, page);
  final walls = [for (final rect in taken) rect.inflate(_gap)];
  final lefts = {
    wanted.left,
    for (final wall in walls) ...[wall.left - board.width, wall.right],
  }.where((left) => left >= page.left && left + board.width <= page.right);
  final tops = {
    wanted.top,
    for (final wall in walls) ...[wall.top - board.height, wall.bottom],
  }.where((top) => top >= page.top && top + board.height <= page.bottom).toList();
  Rect? best;
  var leastCost = double.infinity;
  for (final left in lefts) {
    final aside = (left - wanted.left).abs() * _sidewaysCost;
    if (aside >= leastCost) continue;
    for (final top in tops) {
      final down = top - wanted.top;
      final cost = aside + (down < 0 ? -down * _upCost : down);
      if (cost >= leastCost) continue;
      final moved = Rect.fromLTWH(left, top, board.width, board.height);
      // Against a wall is free: rounding must not make it touch.
      if (walls.any(moved.deflate(_roundingError).overlaps)) continue;
      (best, leastCost) = (moved, cost);
    }
  }
  return best;
}

/// The solid boards of [signs] with their shadows. Signs whose words fade have them in a layer of
/// their own, so that nothing under a board ever shows through it.
class TownSignBoardsPainter extends CustomPainter {
  const TownSignBoardsPainter({required this.signs, required this.colors});

  final List<TownSign> signs;
  final MapColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (final sign in signs) {
      _paintBoard(canvas, sign, colors);
    }
  }

  @override
  bool shouldRepaint(TownSignBoardsPainter oldDelegate) =>
      !identical(oldDelegate.signs, signs) || oldDelegate.colors != colors;
}

RRect _shapeOf(TownSign sign) => RRect.fromRectAndRadius(sign.board, _corner);

void _paintBoard(Canvas canvas, TownSign sign, MapColors colors) {
  final board = _shapeOf(sign);
  canvas
    ..drawRRect(
      board.shift(_shadowDown).inflate(_shadowSpread),
      Paint()
        ..color = MapColors.signShadow
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, _shadowBlur),
    )
    ..drawRRect(board, Paint()..color = colors.surface);
}

/// The signs, over the town and its small movements.
class TownSignsPainter extends CustomPainter {
  const TownSignsPainter({required this.signs, required this.colors, this.hasBoards = true});

  final List<TownSign> signs;
  final MapColors colors;

  /// False leaves the boards to a [TownSignBoardsPainter]: only edges and words are painted.
  final bool hasBoards;

  @override
  void paint(Canvas canvas, Size size) {
    for (final sign in signs) {
      if (hasBoards) _paintBoard(canvas, sign, colors);
      final edgeWidth = sign.isOnWalk ? _onWalkEdgeWidth : _edgeWidth;
      canvas.drawRRect(
        _shapeOf(sign).deflate(edgeWidth / 2),
        Paint()
          ..color = sign.isOnWalk
              ? colors.walk
              : colors.ofGenre(sign.kind.genre, shade: sign.shade).signEdge
          ..style = PaintingStyle.stroke
          ..strokeWidth = edgeWidth,
      );
      _paintNumbers(canvas, sign);
      final middle = sign.board.center.dx;
      final top = sign.board.top + _padding.top;
      sign._name.paint(canvas, Offset(middle - sign._name.width / 2, top));
      final songs = sign._songs;
      songs?.paint(canvas, Offset(middle - songs.width / 2, top + sign._name.height));
    }
  }

  /// Before the sign's words, which stay whole.
  void _paintNumbers(Canvas canvas, TownSign sign) {
    final (numbers, board) = (sign._numbers, sign.numbersBoard);
    if (numbers == null || board == null) return;
    RRect pill(Rect rect) => RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
    canvas
      ..drawRRect(pill(board), Paint()..color = colors.surface)
      ..drawRRect(pill(board.deflate(_numbersEdge)), Paint()..color = colors.walk);
    numbers.paint(canvas, board.center - numbers.size.center(Offset.zero));
  }

  @override
  bool shouldRepaint(TownSignsPainter oldDelegate) =>
      !identical(oldDelegate.signs, signs) ||
      oldDelegate.colors != colors ||
      oldDelegate.hasBoards != hasBoards;
}
