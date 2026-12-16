import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme/app_dimensions.dart';

/// Where Now playing's snackbars float (review R2-E03: at the bottom they hid the Queue, Sound,
/// Chords and Lyrics buttons for 4 s): their bottom edge sits just inside the bottom of [art] (the
/// cover, or the lyrics), so they cover no button. In landscape they also keep to the art's
/// column. [art] and [page] (the page's Scaffold, which places the snackbar) are on-screen rects;
/// the margin counts from [page], because in landscape the page already starts right of the
/// camera cutout. [media] is the page's MediaQuery; [base] is the theme's usual margin.
EdgeInsets nowPlayingSnackBarMargin({
  required Rect art,
  required Rect page,
  required MediaQueryData media,
  required EdgeInsets base,
}) {
  final inPage = art.shift(-page.topLeft);
  final size = page.size;
  // The Scaffold floats a snackbar on top of this line (the system navigation bar's top).
  final floor = size.height - media.padding.bottom;
  final highest = math.max(base.bottom, floor - media.padding.top - _roomAbove);
  final bottom = (floor - inPage.bottom + _overlap).clamp(base.bottom, highest).toDouble();
  if (size.width <= size.height) return base.copyWith(bottom: bottom);
  // The snackbar adds the side insets the page still has (a cutout or navigation bar that no
  // guard has taken off) itself.
  return EdgeInsets.fromLTRB(
    math.max(base.left, inPage.left - media.padding.left),
    base.top,
    math.max(base.right, size.width - inPage.right - media.padding.right),
    bottom,
  );
}

/// How far the snackbar reaches up into the art's bottom edge.
const double _overlap = AppSpacing.md;

/// Room the snackbar keeps above itself, so it never rises under the status bar when the art
/// has scrolled off the top.
const double _roomAbove = 96;

/// Tells [onRect] where its child is on screen (global coordinates) whenever that changes. It
/// checks after every frame the app draws (it never asks for a frame itself): a parent that moves
/// without repainting this child, as after a rotation, would leave a check made while painting
/// out of date.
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
  bool _isChecking = false;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    if (_isChecking) return;
    _isChecking = true;
    SchedulerBinding.instance.addPostFrameCallback(_check);
  }

  void _check(Duration _) {
    if (!attached) {
      _isChecking = false;
      return;
    }
    if (hasSize) {
      final rect = localToGlobal(Offset.zero) & size;
      if (rect != _reported) {
        _reported = rect;
        onRect(rect);
      }
    }
    SchedulerBinding.instance.addPostFrameCallback(_check);
  }
}
