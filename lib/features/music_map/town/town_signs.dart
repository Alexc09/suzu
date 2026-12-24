import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart' show CustomPainter;

import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import 'town_scene.dart';

const _padding = EdgeInsets.fromLTRB(9, 3, 9, 4);
const _widest = 150.0;

/// Bigger signs would cover each other.
const _largestTextScale = 1.3;

/// A sign hangs this share of the patch's radius under its middle.
const _hangsUnderMiddle = 0.56;
const _pageEdge = 6.0;
const _touching = 2.0;
const _pushGap = 4.0;
const _corner = Radius.circular(9);
const _edgeWidth = 1.5;
const _shadowDown = Offset(0, 2);
const _shadowBlur = 3.0;
const _shadowSpread = -2.0;

/// The words of one sign, such as "Calm piano" and "127 songs".
typedef SignText = ({MapKind kind, String name, String songs});

/// One sign: where it hangs and its words.
class TownSign {
  TownSign._(this.kind, this._name, this._songs, this._board);

  final MapKind kind;
  final TextPainter _name;
  final TextPainter? _songs;
  Rect _board;

  Rect get board => _board;
  bool get showsSongs => _songs != null;

  bool _touches(TownSign other) => _board.inflate(_touching).overlaps(other._board);
}

/// Hangs the signs on their patches, inside a page of [width] and [height]. Where two touch, the
/// lower one moves down, and signs that end up under the page push the others up; when that does not
/// help, all signs leave out their song counts.
List<TownSign> layoutTownSigns({
  required TownScene scene,
  required List<SignText> texts,
  required double width,
  required double height,
  required TextStyle nameStyle,
  required TextStyle songsStyle,
  required TextScaler textScaler,
}) {
  final scaler = textScaler.clamp(maxScaleFactor: _largestTextScale);
  final byKind = {for (final n in scene.neighbourhoods) n.kind: n};
  List<TownSign> hang(TextStyle? songsStyle) => [
    for (final text in texts)
      if (byKind[text.kind] case final at?) _hang(text, at, width, nameStyle, songsStyle, scaler),
  ];
  final signs = hang(songsStyle);
  if (_moveApart(signs, height)) return signs;
  final withoutSongs = hang(null);
  _moveApart(withoutSongs, height);
  return withoutSongs;
}

TownSign _hang(
  SignText text,
  Neighbourhood at,
  double width,
  TextStyle nameStyle,
  TextStyle? songsStyle,
  TextScaler scaler,
) {
  final widest = math.min(scaler.scale(_widest), width - _pageEdge * 2) - _padding.horizontal;
  TextPainter words(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout(maxWidth: math.max(0, widest));
  final name = words(text.name, nameStyle);
  final songs = songsStyle == null ? null : words(text.songs, songsStyle);
  final size = _padding.inflateSize(
    Size(math.max(name.width, songs?.width ?? 0), name.height + (songs?.height ?? 0)),
  );
  final centre = at.place.centre + Offset(0, at.place.radius * _hangsUnderMiddle);
  final nearestEdge = size.width / 2 + _pageEdge;
  return TownSign._(
    text.kind,
    name,
    songs,
    Rect.fromCenter(
      center: Offset(math.max(nearestEdge, math.min(width - nearestEdge, centre.dx)), centre.dy),
      width: size.width,
      height: size.height,
    ),
  );
}

/// False when some still touch.
bool _moveApart(List<TownSign> signs, double height) {
  if (!_pushAlong(signs, 1)) return false;
  if (signs.every((sign) => sign._board.bottom <= height)) return true;
  for (final sign in signs) {
    sign._board = sign._board.translate(0, math.min(0, height - sign._board.bottom));
  }
  return _pushAlong(signs, -1);
}

/// Moves the second of two signs that touch: the lower one down ([direction] 1) or the upper one up
/// (-1). False when some still touch.
bool _pushAlong(List<TownSign> signs, int direction) {
  for (var round = 0; round <= signs.length; round++) {
    var moved = false;
    for (final first in signs) {
      for (final second in signs) {
        if (identical(first, second) || !first._touches(second)) continue;
        if ((second._board.top - first._board.top) * direction < 0) continue;
        final by = direction > 0
            ? first._board.bottom + _pushGap - second._board.top
            : first._board.top - _pushGap - second._board.bottom;
        second._board = second._board.translate(0, by);
        moved = true;
      }
    }
    if (!moved) return true;
  }
  return false;
}

/// The signs, over the town and its small movements.
class TownSignsPainter extends CustomPainter {
  const TownSignsPainter({required this.signs, required this.colors});

  final List<TownSign> signs;
  final MapColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    for (final sign in signs) {
      final board = RRect.fromRectAndRadius(sign._board, _corner);
      canvas
        ..drawRRect(
          board.shift(_shadowDown).inflate(_shadowSpread),
          Paint()
            ..color = MapColors.signShadow
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, _shadowBlur),
        )
        ..drawRRect(board, Paint()..color = colors.surface)
        ..drawRRect(
          board.deflate(_edgeWidth / 2),
          Paint()
            ..color = colors.neighbourhoods[sign.kind.base.index].signEdge
            ..style = PaintingStyle.stroke
            ..strokeWidth = _edgeWidth,
        );
      final middle = sign._board.center.dx;
      final top = sign._board.top + _padding.top;
      sign._name.paint(canvas, Offset(middle - sign._name.width / 2, top));
      final songs = sign._songs;
      songs?.paint(canvas, Offset(middle - songs.width / 2, top + sign._name.height));
    }
  }

  @override
  bool shouldRepaint(TownSignsPainter oldDelegate) =>
      !identical(oldDelegate.signs, signs) || oldDelegate.colors != colors;
}
