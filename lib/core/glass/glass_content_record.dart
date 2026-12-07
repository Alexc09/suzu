import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

/// One step of building a scene: a layer with what is in it, or a drawing.
class _Step {
  _Step(this.values, [this.layer]);

  final List<Object?> values;

  /// What the engine made of it, or the layer that was added again unchanged.
  final ui.EngineLayer? layer;
  final List<_Step> children = [];
  bool isRetained = false;

  /// Whether this step draws the same as [before] did. A layer that Flutter adds again unchanged is
  /// known by its engine layer, so nothing inside it has to be compared.
  bool drawsSameAs(_Step before) {
    if (isRetained) return identical(layer, before.layer);
    if (before.isRetained || !listEquals(values, before.values)) return false;
    if (children.length != before.children.length) return false;
    for (var i = 0; i < children.length; i++) {
      if (!children[i].drawsSameAs(before.children[i])) return false;
    }
    return true;
  }
}

/// A [ui.SceneBuilder] that also writes down what it was given. Two records tell whether the page
/// behind the glass changed, so a frame in which only the glass itself moved takes no new picture.
/// Flutter keeps that knowledge private (`Layer._needsAddToScene`).
class GlassContentRecord implements ui.SceneBuilder {
  GlassContentRecord() {
    _open.add(_root);
  }

  final ui.SceneBuilder _builder = ui.SceneBuilder();
  final _Step _root = _Step(const []);
  final List<_Step> _open = [];

  bool drawsSameAs(GlassContentRecord? before) => before != null && _root.drawsSameAs(before._root);

  T _push<T extends ui.EngineLayer>(T layer, List<Object?> values) {
    final step = _Step([T, ...values], layer);
    _open.last.children.add(step);
    _open.add(step);
    return layer;
  }

  void _add(List<Object?> values) => _open.last.children.add(_Step(values));

  @override
  ui.TransformEngineLayer pushTransform(Float64List matrix4, {ui.TransformEngineLayer? oldLayer}) =>
      _push(_builder.pushTransform(matrix4, oldLayer: oldLayer), [...matrix4]);

  @override
  ui.OffsetEngineLayer pushOffset(double dx, double dy, {ui.OffsetEngineLayer? oldLayer}) =>
      _push(_builder.pushOffset(dx, dy, oldLayer: oldLayer), [dx, dy]);

  @override
  ui.ClipRectEngineLayer pushClipRect(
    ui.Rect rect, {
    ui.Clip clipBehavior = ui.Clip.antiAlias,
    ui.ClipRectEngineLayer? oldLayer,
  }) => _push(_builder.pushClipRect(rect, clipBehavior: clipBehavior, oldLayer: oldLayer), [
    rect,
    clipBehavior,
  ]);

  @override
  ui.ClipRRectEngineLayer pushClipRRect(
    ui.RRect rrect, {
    ui.Clip clipBehavior = ui.Clip.antiAlias,
    ui.ClipRRectEngineLayer? oldLayer,
  }) => _push(_builder.pushClipRRect(rrect, clipBehavior: clipBehavior, oldLayer: oldLayer), [
    rrect,
    clipBehavior,
  ]);

  @override
  ui.ClipRSuperellipseEngineLayer pushClipRSuperellipse(
    ui.RSuperellipse rsuperellipse, {
    ui.Clip clipBehavior = ui.Clip.antiAlias,
    ui.ClipRSuperellipseEngineLayer? oldLayer,
  }) => _push(
    _builder.pushClipRSuperellipse(rsuperellipse, clipBehavior: clipBehavior, oldLayer: oldLayer),
    [rsuperellipse, clipBehavior],
  );

  @override
  ui.ClipPathEngineLayer pushClipPath(
    ui.Path path, {
    ui.Clip clipBehavior = ui.Clip.antiAlias,
    ui.ClipPathEngineLayer? oldLayer,
  }) => _push(_builder.pushClipPath(path, clipBehavior: clipBehavior, oldLayer: oldLayer), [
    path,
    clipBehavior,
  ]);

  @override
  ui.OpacityEngineLayer pushOpacity(
    int alpha, {
    ui.Offset? offset = ui.Offset.zero,
    ui.OpacityEngineLayer? oldLayer,
  }) => _push(_builder.pushOpacity(alpha, offset: offset, oldLayer: oldLayer), [alpha, offset]);

  @override
  ui.ColorFilterEngineLayer pushColorFilter(
    ui.ColorFilter filter, {
    ui.ColorFilterEngineLayer? oldLayer,
  }) => _push(_builder.pushColorFilter(filter, oldLayer: oldLayer), [filter]);

  @override
  ui.ImageFilterEngineLayer pushImageFilter(
    ui.ImageFilter filter, {
    ui.Offset offset = ui.Offset.zero,
    ui.ImageFilterEngineLayer? oldLayer,
  }) =>
      _push(_builder.pushImageFilter(filter, offset: offset, oldLayer: oldLayer), [filter, offset]);

  @override
  ui.BackdropFilterEngineLayer pushBackdropFilter(
    ui.ImageFilter filter, {
    ui.BlendMode blendMode = ui.BlendMode.srcOver,
    ui.BackdropFilterEngineLayer? oldLayer,
    int? backdropId,
  }) => _push(
    _builder.pushBackdropFilter(
      filter,
      blendMode: blendMode,
      oldLayer: oldLayer,
      backdropId: backdropId,
    ),
    [filter, blendMode, backdropId],
  );

  @override
  ui.ShaderMaskEngineLayer pushShaderMask(
    ui.Shader shader,
    ui.Rect maskRect,
    ui.BlendMode blendMode, {
    ui.ShaderMaskEngineLayer? oldLayer,
    ui.FilterQuality filterQuality = ui.FilterQuality.low,
  }) => _push(
    _builder.pushShaderMask(
      shader,
      maskRect,
      blendMode,
      oldLayer: oldLayer,
      filterQuality: filterQuality,
    ),
    [shader, maskRect, blendMode, filterQuality],
  );

  @override
  void pop() {
    _builder.pop();
    _open.removeLast();
  }

  @override
  void addRetained(ui.EngineLayer retainedLayer) {
    _builder.addRetained(retainedLayer);
    _open.last.children.add(_Step(const [], retainedLayer)..isRetained = true);
  }

  @override
  void addPerformanceOverlay(int enabledOptions, ui.Rect bounds) =>
      _builder.addPerformanceOverlay(enabledOptions, bounds);

  @override
  void addPicture(
    ui.Offset offset,
    ui.Picture picture, {
    bool isComplexHint = false,
    bool willChangeHint = false,
  }) {
    _builder.addPicture(
      offset,
      picture,
      isComplexHint: isComplexHint,
      willChangeHint: willChangeHint,
    );
    _add([offset, picture]);
  }

  @override
  void addTexture(
    int textureId, {
    ui.Offset offset = ui.Offset.zero,
    double width = 0.0,
    double height = 0.0,
    bool freeze = false,
    ui.FilterQuality filterQuality = ui.FilterQuality.low,
  }) {
    _builder.addTexture(
      textureId,
      offset: offset,
      width: width,
      height: height,
      freeze: freeze,
      filterQuality: filterQuality,
    );
    // A video frame can change without any other sign: never equal to the one before.
    _add([Object()]);
  }

  @override
  void addPlatformView(
    int viewId, {
    ui.Offset offset = ui.Offset.zero,
    double width = 0.0,
    double height = 0.0,
  }) {
    _builder.addPlatformView(viewId, offset: offset, width: width, height: height);
    _add([Object()]);
  }

  @override
  ui.Scene build() => _builder.build();
}
