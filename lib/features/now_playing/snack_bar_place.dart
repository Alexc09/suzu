import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_dimensions.dart';

/// Where Now playing's snackbars float (review R2-E03: at the bottom they hid the Queue, Sound,
/// Speed and Lyrics buttons for 4 s): their bottom edge sits just inside the bottom of [art] (the
/// cover, or the lyrics), so they cover no button. In landscape they also keep to the art's
/// column. [base] is the theme's usual margin.
EdgeInsets nowPlayingSnackBarMargin({
  required Rect art,
  required MediaQueryData media,
  required EdgeInsets base,
}) {
  final size = media.size;
  // The Scaffold floats a snackbar on top of this line (the system navigation bar's top).
  final floor = size.height - media.padding.bottom;
  final highest = math.max(base.bottom, floor - media.padding.top - _roomAbove);
  final bottom = (floor - art.bottom + _overlap).clamp(base.bottom, highest).toDouble();
  if (size.width <= size.height) return base.copyWith(bottom: bottom);
  return EdgeInsets.fromLTRB(
    math.max(base.left, art.left),
    base.top,
    math.max(base.right, size.width - art.right),
    bottom,
  );
}

/// How far the snackbar reaches up into the art's bottom edge.
const double _overlap = AppSpacing.md;

/// Room the snackbar keeps above itself, so it never rises under the status bar when the art
/// has scrolled off the top.
const double _roomAbove = 96;

/// Tells [onRect] where its child is on screen (global coordinates) after each frame that moved
/// or resized it.
class RectReporter extends SingleChildRenderObjectWidget {
  const RectReporter({super.key, required this.onRect, super.child});

  final ValueChanged<Rect> onRect;

  @override
  RenderObject createRenderObject(BuildContext context) => RenderRectReporter(onRect);

  @override
  void updateRenderObject(BuildContext context, RenderRectReporter renderObject) =>
      renderObject.onRect = onRect;
}

/// The render side of [RectReporter].
class RenderRectReporter extends RenderProxyBox {
  RenderRectReporter(this.onRect);

  ValueChanged<Rect> onRect;
  Rect? _reported;

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final rect = localToGlobal(Offset.zero) & size;
    if (rect == _reported) return;
    _reported = rect;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) onRect(rect);
    });
  }
}
