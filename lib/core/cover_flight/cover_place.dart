import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../widgets/song_cover.dart';

/// The mini player's cover, as Now playing sees it when its cover flies there and back.
final miniCoverPlaceProvider = Provider<CoverPlace>((ref) => CoverPlace());

/// Where a cover is on the screen, and how round its corners are.
@immutable
class CoverSpot {
  const CoverSpot({required this.rect, required this.radius});

  final Rect rect;
  final double radius;

  /// [t] may go past 1, as springs do.
  static CoverSpot lerp(CoverSpot a, CoverSpot b, double t) => CoverSpot(
    rect: Rect.lerp(a.rect, b.rect, t)!,
    radius: lerpDouble(a.radius, b.radius, t)!.clamp(0, double.infinity),
  );

  @override
  bool operator ==(Object other) =>
      other is CoverSpot && other.rect == rect && other.radius == radius;

  @override
  int get hashCode => Object.hash(rect, radius);
}

/// One end of a cover's flight. [CoverPlaceBox] is the widget that stands there.
class CoverPlace {
  _RenderCoverPlaceBox? _box;

  /// What the cover at this place shows.
  CoverArt? get art => _box?.art;

  /// The size the cover's picture is decoded for, so a flight can show the same one.
  double? get drawnSize {
    final box = _box;
    return box == null || !box.hasSize ? null : box.drawnSize ?? box.size.width;
  }

  /// Where the cover's place is, or null when it is not on the screen: not built, put away
  /// (selection mode hides the mini player), or under a page that covers everything.
  CoverSpot? get spot {
    final box = _box;
    if (box == null || !box.attached || !box.hasSize || !_isOnStage(box)) return null;
    // The middle and the cover's own size: the mini player is a little squeezed while pressed.
    final middle = box.localToGlobal(box.size.center(Offset.zero));
    return CoverSpot(
      rect: Rect.fromCenter(center: middle, width: box.size.width, height: box.size.height),
      radius: box.radius,
    );
  }

  static bool _isOnStage(RenderObject box) {
    for (var child = box; child.parent != null; child = child.parent!) {
      var isShown = false;
      // Leaves out what is off the stage, also the pages under an opaque one.
      child.parent!.visitChildrenForSemantics((shown) {
        isShown = isShown || identical(shown, child);
      });
      if (!isShown) return false;
    }
    return true;
  }

  Object? _taker;
  ValueGetter<CoverSpot?>? _flyingSpot;

  /// True while the cover is flying.
  bool get isHidden => _taker != null;

  /// Where the cover is now: on its way, or at its place.
  CoverSpot? get currentSpot => _flyingSpot?.call() ?? spot;

  /// Hides the cover here while [taker] shows it at [flyingSpot]. The last taker has it.
  void take(Object taker, ValueGetter<CoverSpot?> flyingSpot) {
    _taker = taker;
    _flyingSpot = flyingSpot;
    _box?.markNeedsPaint();
  }

  bool isTakenBy(Object taker) => identical(_taker, taker);

  /// Shows the cover here again, unless another taker has it by now.
  void giveBack(Object taker) {
    if (!isTakenBy(taker)) return;
    _taker = null;
    _flyingSpot = null;
    _box?.markNeedsPaint();
  }
}

/// Around the cover at [place]. A cover that is flying keeps its room but is not drawn.
class CoverPlaceBox extends SingleChildRenderObjectWidget {
  const CoverPlaceBox({
    super.key,
    required this.place,
    required this.radius,
    this.art,
    this.drawnSize,
    required super.child,
  });

  final CoverPlace place;
  final double radius;
  final CoverArt? art;

  /// Null is the cover's own size.
  final double? drawnSize;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCoverPlaceBox(place)
    ..radius = radius
    ..art = art
    ..drawnSize = drawnSize;

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderCoverPlaceBox)
        ..place = place
        ..radius = radius
        ..art = art
        ..drawnSize = drawnSize;
}

class _RenderCoverPlaceBox extends RenderProxyBox {
  _RenderCoverPlaceBox(this._place);

  double radius = 0;
  CoverArt? art;
  double? drawnSize;

  CoverPlace _place;
  set place(CoverPlace value) {
    if (identical(value, _place)) return;
    _leave();
    _place = value;
    if (attached) _place._box = this;
    markNeedsPaint();
  }

  void _leave() {
    if (identical(_place._box, this)) _place._box = null;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _place._box = this;
  }

  @override
  void detach() {
    _leave();
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!_place.isHidden) super.paint(context, offset);
  }
}
