import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_theme.dart';

/// The part already played, as light inside the glass: brightest along the bottom edge, with a
/// soft end. It is at least as wide as the capsule's round end, or it would not show.
///
/// It asks for a new frame only when its end moves by a pixel of the screen.
class MiniPlayerGlow extends LeafRenderObjectWidget {
  const MiniPlayerGlow({super.key, required this.progress});

  /// How far through the song, 0–1.
  final ValueListenable<double> progress;

  @override
  RenderMiniPlayerGlow createRenderObject(BuildContext context) => RenderMiniPlayerGlow._(
    _GlowLook(
      progress: progress,
      color: context.colors.primary,
      isRtl: Directionality.of(context) == TextDirection.rtl,
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
    ),
  );

  @override
  void updateRenderObject(BuildContext context, RenderMiniPlayerGlow renderObject) =>
      renderObject._update(
        _GlowLook(
          progress: progress,
          color: context.colors.primary,
          isRtl: Directionality.of(context) == TextDirection.rtl,
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
        ),
      );
}

@immutable
class _GlowLook {
  const _GlowLook({
    required this.progress,
    required this.color,
    required this.isRtl,
    required this.pixelRatio,
  });

  final ValueListenable<double> progress;
  final Color color;
  final bool isRtl;
  final double pixelRatio;

  @override
  bool operator ==(Object other) =>
      other is _GlowLook &&
      other.progress == progress &&
      other.color == color &&
      other.isRtl == isRtl &&
      other.pixelRatio == pixelRatio;

  @override
  int get hashCode => Object.hash(progress, color, isRtl, pixelRatio);
}

class RenderMiniPlayerGlow extends RenderBox {
  RenderMiniPlayerGlow._(this._look);

  _GlowLook _look;

  /// The screen pixel where the light ended when it was last painted.
  int? _paintedEnd;

  static const double _minWidth = 32;
  static const double _endFade = 18;
  static const double _lineHeight = 2;
  static const double _lineOpacity = 0.8;

  // From the bottom up.
  static const List<double> _opacities = [0.46, 0.2, 0.1];
  static const List<double> _stops = [0, 0.34, 1];

  void _update(_GlowLook look) {
    if (look == _look) return;
    if (attached) _look.progress.removeListener(_onProgress);
    _look = look;
    if (attached) _look.progress.addListener(_onProgress);
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _look.progress.addListener(_onProgress);
  }

  @override
  void detach() {
    _look.progress.removeListener(_onProgress);
    super.detach();
  }

  void _onProgress() {
    if (_end != _paintedEnd) markNeedsPaint();
  }

  double get _width => math.max(_minWidth, size.width * _look.progress.value.clamp(0.0, 1.0));

  int get _end => (_width * _look.pixelRatio).round();

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  void paint(PaintingContext context, Offset offset) {
    final width = _width;
    _paintedEnd = _end;
    final color = _look.color;
    final canvas = context.canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    if (_look.isRtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final box = Offset.zero & Size(width, size.height);
    canvas.saveLayer(box, Paint());
    canvas.drawRect(
      box,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [for (final opacity in _opacities) color.withValues(alpha: opacity)],
          stops: _stops,
        ).createShader(box),
    );
    canvas.drawRect(
      Rect.fromLTRB(0, size.height - _lineHeight, width, size.height),
      Paint()..color = color.withValues(alpha: _lineOpacity),
    );
    final end = Rect.fromLTRB(width - _endFade, 0, width, size.height);
    canvas
      ..drawRect(
        end,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = const LinearGradient(
            colors: [Color(0xFF000000), Color(0x00000000)],
          ).createShader(end),
      )
      ..restore()
      ..restore();
  }
}
