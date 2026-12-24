import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../theme/app_motion.dart';
import 'glass_paint.dart';
import 'glass_scope.dart';
import 'glass_values.dart';

/// Where the drop is [share] (0–1) of the way through its journey: the front edge runs ahead, the
/// back edge follows, and a stretched drop is a little flatter.
Rect glassDropOnItsWay(Rect from, Rect to, double share) {
  if (share >= 1) return to;
  final front = GlassDropMotion.front.curve.transform(share);
  final back = GlassDropMotion.back.curve.transform(share);
  final isForward = to.left >= from.left;
  final left = from.left + (to.left - from.left) * (isForward ? back : front);
  final right = from.right + (to.right - from.right) * (isForward ? front : back);
  final width = math.max(to.width * GlassDropMotion.minWidthShare, right - left);
  final calmWidth = from.width + (to.width - from.width) * math.min(1, back);
  final heightShare = math
      .sqrt(calmWidth / width)
      .clamp(GlassDropMotion.minHeightShare, GlassDropMotion.maxHeightShare);
  final height = to.height * heightShare;
  // Between words that stand one under the other it goes down or up instead.
  final middle = from.center.dy + (to.center.dy - from.center.dy) * front;
  return Rect.fromLTWH(left, middle - height / 2, width, height);
}

/// Which drop: they differ in colour only.
enum GlassDropKind {
  bottomBar,
  libraryTabs,
  choice;

  GlassDropLook look(GlassControlColors colors, {required bool isGlass}) {
    final scheme = colors.colors;
    final secondary = scheme.secondaryContainer;
    if (!isGlass) {
      if (this == choice) return GlassDropLook.solid(secondary, ring: colors.choiceRingSolid);
      return GlassDropLook.solid(_solidTabFill(scheme));
    }
    final tone = colors.tone;
    if (this == choice) {
      return GlassDropLook(
        top: Color.lerp(tone.topLightColor, secondary, 0.84)!,
        bottom: secondary.withValues(alpha: 0.9),
        ring: colors.choiceRing,
        topLight: tone.topLightColor,
        edgeLight: tone.edgeLightColor,
        hasGlow: true,
        shadows: GlassDropLook.lift,
      );
    }
    final fill = this == bottomBar ? colors.barDrop : colors.tabsDrop;
    return GlassDropLook(
      top: fill,
      bottom: fill,
      topLight: tone.topLightColor,
      edgeLight: tone.edgeLightColor,
      hasGlow: true,
      shadows: GlassDropLook.tabLift,
      hairline: tone.hairline(scheme),
    );
  }
}

/// The solid drop of the bottom bar and the Library tabs. Its word keeps the text colour, so where
/// the tile colour is too dark for it (Fox's near-black tiles), the drop is the glass drop's colour
/// instead: the main colour at 13% over the page. (A choice's picked word is in the tile's icon
/// colour, so its drop keeps the tile colour.)
Color _solidTabFill(ColorScheme scheme) {
  final secondary = scheme.secondaryContainer;
  if (_contrast(scheme.onSurface, secondary) >= _minWordContrast) return secondary;
  return Color.alphaBlend(scheme.primary.withValues(alpha: _pageDropShare), scheme.surface);
}

const double _minWordContrast = 4.5;
const double _pageDropShare = 0.13;

double _contrast(Color a, Color b) {
  final lights = [a.computeLuminance(), b.computeLuminance()]..sort();
  return (lights.last + 0.05) / (lights.first + 0.05);
}

/// Paints the drop behind the picked [GlassDropTarget] inside [child], and moves it there when
/// another one is picked. In a row that scrolls, put it inside the scroll view.
class GlassDropField extends StatefulWidget {
  const GlassDropField({super.key, required this.kind, this.growth = 0, required this.child});

  final GlassDropKind kind;

  /// dp added on every side, for a pressed choice button.
  final double growth;
  final Widget child;

  @override
  State<GlassDropField> createState() => _GlassDropFieldState();
}

class _GlassDropFieldState extends State<GlassDropField> with SingleTickerProviderStateMixin {
  late final AnimationController _journey = AnimationController(
    vsync: this,
    duration: GlassDropMotion.duration,
    value: 1,
  );

  @override
  void dispose() {
    _journey.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _DropArea(
    journey: _journey,
    look: widget.kind.look(
      GlassControlColors.of(context),
      isGlass: GlassHost.programsOf(context) != null,
    ),
    growth: widget.growth,
    isStill: AppMotion.isReduced(context),
    child: widget.child,
  );
}

class _DropArea extends SingleChildRenderObjectWidget {
  const _DropArea({
    required this.journey,
    required this.look,
    required this.growth,
    required this.isStill,
    required super.child,
  });

  final AnimationController journey;
  final GlassDropLook look;
  final double growth;
  final bool isStill;

  @override
  RenderGlassDropField createRenderObject(BuildContext context) => RenderGlassDropField._(this);

  @override
  void updateRenderObject(BuildContext context, RenderGlassDropField renderObject) => renderObject
    .._config = this
    ..markNeedsPaint();
}

class RenderGlassDropField extends RenderProxyBox {
  RenderGlassDropField._(this._config);

  _DropArea _config;
  final Set<_RenderDropTarget> _targets = {};
  _RenderDropTarget? _shownTarget;
  Rect? _from;
  Rect? _to;
  bool _isAboutToLeave = false;

  /// Where the drop was painted last, or null when nothing is picked.
  @visibleForTesting
  Rect? get dropBox => _shown;
  Rect? _shown;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _config.journey.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _config.journey.removeListener(markNeedsPaint);
    super.detach();
  }

  Rect? _place() {
    _RenderDropTarget? picked;
    for (final target in _targets) {
      if (target._isPicked) picked = target;
    }
    if (picked == null || !picked.hasSize) {
      _shownTarget = null;
      return null;
    }
    final box = picked._dropBoxIn(this);
    if (_shownTarget == null || _config.isStill) {
      _from = box;
    } else if (!identical(picked, _shownTarget)) {
      // It leaves from where it is now, also when it is still on its way.
      _from = _shown ?? box;
      _leaveAfterThisFrame();
    }
    _shownTarget = picked;
    _to = box;
    if (_isAboutToLeave) return _from;
    return glassDropOnItsWay(_from!, box, _config.journey.value);
  }

  /// An animation can't be started while painting.
  void _leaveAfterThisFrame() {
    if (_isAboutToLeave) return;
    _isAboutToLeave = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _isAboutToLeave = false;
      if (attached && _to != null) _config.journey.forward(from: 0);
    });
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final box = _shown = _place();
    if (box != null) {
      _config.look.paint(context.canvas, box.shift(offset).inflate(_config.growth));
    }
    super.paint(context, offset);
  }
}

/// One of the words the drop can be behind. Must be inside a [GlassDropField].
class GlassDropTarget extends SingleChildRenderObjectWidget {
  const GlassDropTarget({
    super.key,
    required this.isPicked,
    this.outset = EdgeInsets.zero,
    this.height,
    required super.child,
  });

  final bool isPicked;

  /// How far the drop reaches past [child]; negative sides are not allowed, use a padded child.
  final EdgeInsets outset;

  /// The drop's height, centred on [child]. Null takes the child's height with [outset].
  final double? height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderDropTarget(isPicked: isPicked, outset: outset, dropHeight: height);

  @override
  void updateRenderObject(BuildContext context, covariant RenderObject renderObject) =>
      (renderObject as _RenderDropTarget)._update(isPicked, outset, height);
}

class _RenderDropTarget extends RenderProxyBox {
  _RenderDropTarget({required this._isPicked, required this._outset, required this._dropHeight});

  bool _isPicked;
  EdgeInsets _outset;
  double? _dropHeight;
  RenderGlassDropField? _field;

  void _update(bool isPicked, EdgeInsets outset, double? dropHeight) {
    if (isPicked == _isPicked && outset == _outset && dropHeight == _dropHeight) return;
    _isPicked = isPicked;
    _outset = outset;
    _dropHeight = dropHeight;
    _field?.markNeedsPaint();
  }

  Rect _dropBoxIn(RenderBox field) {
    final box = MatrixUtils.transformRect(
      getTransformTo(field),
      _outset.inflateRect(Offset.zero & size),
    );
    final height = _dropHeight;
    if (height == null) return box;
    return Rect.fromCenter(center: box.center, width: box.width, height: height);
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    RenderObject? up = parent;
    while (up != null && up is! RenderGlassDropField) {
      up = up.parent;
    }
    assert(up != null, 'A GlassDropTarget must be inside a GlassDropField.');
    _field = (up as RenderGlassDropField?)?.._targets.add(this);
  }

  @override
  void detach() {
    _field?._targets.remove(this);
    _field = null;
    super.detach();
  }
}
