import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'glass_engine.dart';
import 'glass_paint.dart';
import 'glass_pane_uniforms.dart';
import 'glass_picture.dart';
import 'glass_scope.dart';
import 'glass_values.dart';

/// A floating piece of liquid glass with [child] on it: shadow, glass, content. It takes its
/// [child]'s size. Where glass can't or must not be drawn it is a plain surface of the same shape
/// (see [GlassHost]).
///
/// It may be moved, scaled and resized every frame. Everything that lies on the glass must be in
/// [child]: what is painted over the piece from outside shows up in its own blur.
class GlassPane extends StatelessWidget {
  const GlassPane({super.key, required this.kind, this.radius, required this.child});

  final GlassKind kind;

  /// Corner radius, for a piece that changes shape (a growing menu). Null uses the design's.
  final double? radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => _PaneArea(
    kind: kind,
    radius: radius ?? kind.radius,
    veilOpacity: 1,
    pieces: GlassScope.maybePiecesOf(context),
    programs: GlassHost.programsOf(context),
    colors: context.colors,
    appColors: context.appColors,
    shadows: context.appColors.shadows,
    pixelRatio: MediaQuery.devicePixelRatioOf(context),
    child: Material(type: MaterialType.transparency, child: child),
  );
}

/// The fade behind a top bar, shown once the page has scrolled. Put the bar's title and buttons in
/// [child]: glass buttons in it know that they lie on the fade. Make it [GlassVeil.fadeHeight]
/// − 16 = 28 dp taller than the bar, so that it fades out under it.
class GlassVeilPane extends StatelessWidget {
  const GlassVeilPane({
    super.key,
    this.kind = GlassKind.topVeil,
    required this.isShown,
    required this.child,
  });

  final GlassKind kind;
  final bool isShown;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    assert(kind.style == GlassStyle.veil, '$kind is not a veil: use GlassPane.');
    final content = Material(type: MaterialType.transparency, child: child);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isShown ? 1 : 0),
      // A short fade stays under Android's "Remove animations".
      duration: GlassVeil.fade,
      builder: (context, opacity, content) => _PaneArea(
        kind: kind,
        radius: 0,
        veilOpacity: opacity,
        pieces: GlassScope.maybePiecesOf(context),
        programs: GlassHost.programsOf(context),
        colors: context.colors,
        appColors: context.appColors,
        shadows: const [],
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
        child: content,
      ),
      child: content,
    );
  }
}

class _PaneArea extends SingleChildRenderObjectWidget {
  _PaneArea({
    required this.kind,
    required this.radius,
    required this.veilOpacity,
    required this.pieces,
    required this.programs,
    required this.colors,
    required AppColors appColors,
    required this.shadows,
    required this.pixelRatio,
    required super.child,
  }) : tone = GlassTone.of(colors.brightness, isPastel: appColors.isPastel),
       tint = kind.tintColor(colors, appColors),
       solidColor = kind.solidColor(colors, appColors);

  final GlassKind kind;
  final double radius;
  final double veilOpacity;
  final GlassScopePieces? pieces;
  final GlassPrograms? programs;
  final ColorScheme colors;
  final GlassTone tone;
  final Color tint;
  final Color solidColor;
  final List<BoxShadow> shadows;
  final double pixelRatio;

  bool looksLike(_PaneArea other) =>
      kind == other.kind &&
      radius == other.radius &&
      veilOpacity == other.veilOpacity &&
      pieces == other.pieces &&
      programs == other.programs &&
      colors == other.colors &&
      tone == other.tone &&
      tint == other.tint &&
      solidColor == other.solidColor &&
      listEquals(shadows, other.shadows) &&
      pixelRatio == other.pixelRatio;

  @override
  RenderGlassPane createRenderObject(BuildContext context) => RenderGlassPane._(this);

  @override
  void updateRenderObject(BuildContext context, RenderGlassPane renderObject) =>
      renderObject._update(this);
}

class RenderGlassPane extends RenderProxyBox implements GlassPiece {
  RenderGlassPane._(this._config);

  _PaneArea _config;
  ui.FragmentShader? _shader;

  /// Whether the last drawing was real glass.
  @visibleForTesting
  bool isDrawnAsGlass = false;

  void _update(_PaneArea config) {
    final old = _config;
    _config = config;
    if (config.looksLike(old)) return;
    if (config.programs != old.programs) _dropShader();
    if (config.pieces != old.pieces && attached) {
      old.pieces?.remove(this);
      config.pieces?.add(this);
    }
    markNeedsPaint();
  }

  void _dropShader() {
    _shader?.dispose();
    _shader = null;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _config.pieces?.add(this);
  }

  @override
  void detach() {
    _config.pieces?.remove(this);
    super.detach();
  }

  @override
  bool get isRepaintBoundary => true;

  @override
  OffsetLayer updateCompositedLayer({required covariant OffsetLayer? oldLayer}) {
    final pane = (oldLayer as _PaneLayer?) ?? _PaneLayer(this);
    // Painted again: the drawing may look different, also when no child layer changed.
    return pane..onPainted();
  }

  /// A floating piece covers what is under it, also between its buttons.
  @override
  bool hitTestSelf(Offset position) => _config.kind.style != GlassStyle.veil;

  @override
  Layer? get pieceLayer => layer;

  bool get _isVisible =>
      !size.isEmpty && (_config.kind.style != GlassStyle.veil || _config.veilOpacity > 0);

  @override
  bool needsPicture(RenderBox scope) =>
      _isVisible &&
      MatrixUtils.transformRect(
        getTransformTo(scope),
        Offset.zero & size,
      ).overlaps(Offset.zero & scope.size);

  double get _radius => math.min(_config.radius, size.shortestSide / 2);

  /// The fade this piece lies on, if it is inside one that shows.
  GlassVeilUnder? _veilUnder() {
    for (RenderObject? up = parent; up != null && up is! RenderGlassScope; up = up.parent) {
      if (up is! RenderGlassPane || up._config.kind.style != GlassStyle.veil) continue;
      if (!up._isVisible) return null;
      final toVeil = getTransformTo(up);
      final top = MatrixUtils.transformPoint(toVeil, Offset.zero).dy;
      final scale = MatrixUtils.transformPoint(toVeil, const Offset(0, 1)).dy - top;
      return (
        opacity: up._config.veilOpacity,
        bottom: scale == 0 ? 0 : (up.size.height - top) / scale,
        kind: up._config.kind,
      );
    }
    return null;
  }

  /// The numbers for the shader, or null when this piece has to be solid.
  List<double>? _uniforms(GlassPicture? picture) {
    final scope = _config.pieces?.scope;
    if (_config.programs == null || picture == null || scope == null) return null;
    final toScope = getTransformTo(scope);
    final origin = MatrixUtils.transformPoint(toScope, Offset.zero);
    final unit = MatrixUtils.transformPoint(toScope, const Offset(1, 1)) - origin;
    return glassPaneUniforms(
      kind: _config.kind,
      tone: _config.tone,
      colors: _config.colors,
      tint: _config.tint,
      size: size,
      radius: _radius,
      pixelRatio: _config.pixelRatio,
      origin: origin,
      scale: Size(unit.dx, unit.dy),
      area: picture.area,
      texels: picture.texels,
      veilOpacity: _config.veilOpacity,
      veilUnder: _config.kind.style == GlassStyle.veil ? null : _veilUnder(),
    );
  }

  void _draw(Canvas canvas, GlassPicture? picture, List<double>? uniforms) {
    final isVeil = _config.kind.style == GlassStyle.veil;
    final box = Offset.zero & size;
    if (!isVeil && !_config.kind.isTopEdgeOnly) {
      paintGlassShadow(
        canvas,
        RRect.fromRectAndRadius(box, Radius.circular(_radius)),
        shadows: _config.shadows,
        hairline: _config.kind.hasSoftEdge ? null : _config.tone.hairline(_config.colors),
      );
    }
    isDrawnAsGlass = uniforms != null;
    if (uniforms == null) return _drawSolid(canvas, box, isVeil: isVeil);
    final shader = _shader ??= _config.programs!.pane.fragmentShader();
    for (var i = 0; i < uniforms.length; i++) {
      shader.setFloat(i, uniforms[i]);
    }
    shader
      ..setImageSampler(0, picture!.image, filterQuality: FilterQuality.low)
      ..setImageSampler(1, picture.levels, filterQuality: FilterQuality.low);
    // One pixel more on each side for the smooth edge; bars and fades end with the screen.
    final edge = isVeil || _config.kind.isTopEdgeOnly ? 0.0 : 1 / _config.pixelRatio;
    canvas.drawRect(box.inflate(edge), Paint()..shader = shader);
  }

  void _drawSolid(Canvas canvas, Rect box, {required bool isVeil}) {
    final color = _config.solidColor;
    final paint = Paint()..color = color;
    if (isVeil) {
      Color at(double strength) =>
          color.withValues(alpha: color.a * _config.veilOpacity * strength);
      final fadeShare = math.min(1.0, GlassVeil.fadeHeight / size.height);
      paint.shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [at(0), at(GlassVeil.middleStrength), at(1)],
        stops: [0, fadeShare / 2, fadeShare],
      ).createShader(box);
    }
    canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(_radius)), paint);
  }

  @override
  void dispose() {
    _dropShader();
    super.dispose();
  }
}

/// Draws the glass under its children while the scene is built: by then the picture of this very
/// frame has been taken, and the piece's place on the page is final.
class _PaneLayer extends OffsetLayer {
  _PaneLayer(this._pane);

  final RenderGlassPane _pane;
  ui.Picture? _drawing;
  GlassPicture? _drawnPicture;
  List<double>? _drawnUniforms;

  void onPainted() {
    _dropDrawing();
    markNeedsAddToScene();
  }

  void _dropDrawing() {
    _drawing?.dispose();
    _drawing = null;
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    final pieces = _pane._config.pieces;
    if (pieces != null && pieces.areHidden) return;
    engineLayer = builder.pushOffset(
      offset.dx,
      offset.dy,
      oldLayer: engineLayer as ui.OffsetEngineLayer?,
    );
    if (_pane._isVisible) builder.addPicture(Offset.zero, _currentDrawing(pieces?.picture));
    addChildrenToScene(builder);
    builder.pop();
  }

  ui.Picture _currentDrawing(GlassPicture? picture) {
    final uniforms = _pane._uniforms(picture);
    final old = _drawing;
    if (old != null && identical(picture, _drawnPicture) && listEquals(uniforms, _drawnUniforms)) {
      return old;
    }
    _dropDrawing();
    final recorder = ui.PictureRecorder();
    _pane._draw(Canvas(recorder), picture, uniforms);
    _drawnPicture = picture;
    _drawnUniforms = uniforms;
    return _drawing = recorder.endRecording();
  }

  @override
  void dispose() {
    _dropDrawing();
    super.dispose();
  }
}
