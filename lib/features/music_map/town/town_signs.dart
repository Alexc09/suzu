import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import '../layout/town_plots.dart';
import 'town_height.dart';
import 'town_scene.dart';
import 'town_walk.dart' show mostNumbersOnSign, walkNumbersOnSign;

const _padding = EdgeInsets.fromLTRB(9, 3, 9, 4);
const _widest = 150.0;

/// A neighbourhood with at most this many songs has a small sign: name and number on one line, so
/// that in a big library the signs of tiny places do not pile up.
const mostSongsOnSmallSign = 2;
const _smallPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 2);
const _smallEdgeWidth = 1.0;

/// The least height a finger can hit.
const _touchHeight = 48.0;

/// A sign leaves this much of the page free.
const _pageSides = 16.0;

/// A sign has room for a count with at least this many digits, so that a few more songs do not make
/// it wider.
const _fewestDigits = 3;
const _widestDigit = '8';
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

/// Every sign has room for these stop numbers, whether it is on a walk or not.
const _roomForNumbers = '2 · 4 · …';

/// How the words of the signs are written.
class SignStyle {
  SignStyle({
    required this.name,
    required this.songs,
    required this.numbers,
    required this.small,
    required TextScaler scaler,
  }) : scaler = scaler.clamp(maxScaleFactor: largestSignScale);

  final TextStyle name;
  final TextStyle songs;
  final TextStyle numbers;

  /// The one line of a small sign.
  final TextStyle small;
  final TextScaler scaler;

  TextPainter _write(String words, TextStyle style, {double mostWidth = double.infinity}) =>
      TextPainter(
        text: TextSpan(text: words, style: style),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        // Else a name on two lines takes the whole width.
        textWidthBasis: TextWidthBasis.longestLine,
      )..layout(maxWidth: mostWidth);

  TextPainter _writeName(String name, double townWidth) => _write(
    name,
    this.name,
    mostWidth: math.max(
      0,
      math.min(scaler.scale(_widest), townWidth - _pageSides) - _padding.horizontal,
    ),
  );

  /// On one line, unless the page is too narrow for it.
  TextPainter _writeSmall(String words, double townWidth) => _write(
    words,
    small,
    mostWidth: math.max(0, townWidth - _pageSides - _smallPadding.horizontal),
  );
}

/// The room that the sign of a neighbourhood called [name] with [songs] songs needs in a town of
/// [townWidth]. [songsWords] gives the words for a number of songs, [smallWords] those of a small sign
/// (see [mostSongsOnSmallSign]).
SignRoom measureSign({
  required String name,
  required int songs,
  required String Function(int songs) songsWords,
  required String Function(String name, int songs) smallWords,
  required double townWidth,
  required SignStyle style,
}) {
  final numbers = _numbersOver(Rect.zero, style._write(_roomForNumbers, style.numbers).size);
  final numbersSize = Size(numbers.width, -numbers.top);
  if (songs <= mostSongsOnSmallSign) {
    final words = style._writeSmall(smallWords(name, mostSongsOnSmallSign), townWidth);
    return (board: _smallPadding.inflateSize(words.size), numbers: numbersSize);
  }
  final nameSize = style._writeName(name, townWidth).size;
  final digits = math.max(_fewestDigits, '$songs'.length);
  final songsSize = style._write(songsWords(int.parse(_widestDigit * digits)), style.songs).size;
  return (
    board: _padding.inflateSize(
      Size(math.max(nameSize.width, songsSize.width), nameSize.height + songsSize.height),
    ),
    numbers: numbersSize,
  );
}

/// The board for numbers of [size] on the top edge of [board], with its own edge.
Rect _numbersOver(Rect board, Size size) {
  final padded = _numbersPadding.inflateSize(size);
  final width = math.max(padded.width, padded.height);
  return Rect.fromLTWH(
    board.center.dx - width / 2,
    board.top + _numbersOverlap - padded.height,
    width,
    padded.height,
  ).inflate(_numbersEdge);
}

/// The words of one sign, such as "J-pop" and "127 songs". [small] is the whole small sign, such as
/// "Latin 2"; null where the sign has two lines.
typedef SignText = ({MapKind kind, String name, String songs, String? small});

/// One sign: where it hangs and its words.
class TownSign {
  TownSign._(this.kind, this.shade, this.board, this._name, this._songs, this._numbers);

  final MapKind kind;

  /// As in [Neighbourhood.shade].
  final int shade;
  final Rect board;
  final TextPainter _name;

  /// Null on a small sign, whose one line is [_name].
  final TextPainter? _songs;
  final TextPainter? _numbers;

  bool get isOnWalk => _numbers != null;

  bool get isSmall => _songs == null;

  /// The one line of a small sign, or the name.
  String get firstLine => _name.plainText;

  /// The numbers of its stops as they are written; null off the walk.
  String? get numbersWords => _numbers?.plainText;

  /// The board of the numbers with its edge; null off the walk.
  Rect? get numbersBoard => switch (_numbers) {
    final numbers? => _numbersOver(board, numbers.size),
    null => null,
  };

  bool contains(Offset point) => board.contains(point) || (numbersBoard?.contains(point) ?? false);

  /// The board, but never lower than a finger can hit.
  Rect get touchArea => Rect.fromCenter(
    center: board.center,
    width: board.width,
    height: math.max(_touchHeight, board.height),
  );
}

/// The signs of [texts], in that order, each where [scene] has its place. [numbers] are the stops of
/// the walk that shows, such as 2 and 4: a sign without any is not on it.
List<TownSign> hangSigns({
  required TownScene scene,
  required List<SignText> texts,
  required SignStyle style,
  Map<MapKind, List<int>> numbers = const {},
}) {
  final byKind = {for (final n in scene.neighbourhoods) n.kind: n};
  TownSign sign(SignText text, Neighbourhood at) => TownSign._(
    text.kind,
    at.shade,
    at.place.sign,
    switch (text.small) {
      final words? => style._writeSmall(words, scene.layout.width),
      null => style._writeName(text.name, scene.layout.width),
    },
    text.small == null ? style._write(text.songs, style.songs) : null,
    switch (numbers[text.kind]) {
      final own? => _numbersIn(at.place.numbers.width, own, style),
      null => null,
    },
  );
  return [
    for (final text in texts)
      if (byKind[text.kind] case final at?) sign(text, at),
  ];
}

/// As many of [numbers] as [room] is wide enough for, but always the first.
TextPainter _numbersIn(double room, List<int> numbers, SignStyle style) {
  for (var most = mostNumbersOnSign; ; most--) {
    final words = style._write(walkNumbersOnSign(numbers, most: most), style.numbers);
    if (most == 1 || _numbersOver(Rect.zero, words.size).width <= room) return words;
  }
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
      final edgeWidth = sign.isOnWalk
          ? _onWalkEdgeWidth
          : sign.isSmall
          ? _smallEdgeWidth
          : _edgeWidth;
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
      final top = sign.board.top + (sign.isSmall ? _smallPadding : _padding).top;
      sign._name.paint(canvas, Offset(middle - sign._name.width / 2, top));
      if (sign._songs case final songs?) {
        songs.paint(canvas, Offset(middle - songs.width / 2, top + sign._name.height));
      }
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
