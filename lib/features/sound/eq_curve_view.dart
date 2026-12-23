import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../data/sound/eq_math.dart';
import '../../platform/models.dart';
import 'eq_curve_geometry.dart';
import 'eq_curve_painter.dart';
import 'eq_point_dot.dart';
import 'sound_format.dart';
import 'sound_styles.dart';

/// What the graph reports while the user works on it (Advanced only).
@immutable
class EqCurveGestures {
  const EqCurveGestures({
    required this.onTapEmpty,
    required this.onSelectPoint,
    required this.onMovePoint,
    required this.onRemovePoint,
    required this.onPointQ,
    required this.onPointGainStep,
  });

  /// A tap on empty space: add a point there.
  final void Function(double hz, double db) onTapEmpty;
  final ValueChanged<int> onSelectPoint;
  final void Function(int index, double hz, double db) onMovePoint;

  /// The point was dragged off the graph and let go.
  final ValueChanged<int> onRemovePoint;
  final void Function(int index, double q) onPointQ;

  /// The screen reader's increase (+1) and decrease (−1) on a point.
  final void Function(int index, int steps) onPointGainStep;
}

/// The equalizer graph: the curve springs to each new shape (spec motion "EQ curve"), draws in
/// once when the page opens, and in Advanced takes taps, drags and pinches.
class EqCurveView extends StatefulWidget {
  const EqCurveView({
    super.key,
    required this.sound,
    required this.isAdvanced,
    required this.selectedPoint,
    required this.gestures,
  });

  final OutputSound sound;
  final bool isAdvanced;
  final int? selectedPoint;
  final EqCurveGestures gestures;

  @override
  State<EqCurveView> createState() => _EqCurveViewState();
}

class _EqCurveViewState extends State<EqCurveView> with TickerProviderStateMixin {
  /// A change bigger than this (at any frequency) morphs; smaller ones (a slider step, a drag)
  /// follow at once, as in the design's `commit(true)`.
  static const double _morphFromDb = 1;

  /// The line draws in over 700 ms after a 120 ms wait; the fill fades in over 500 ms after
  /// 420 ms (design `onOpen`).
  static const Duration _introLength = Duration(milliseconds: 920);
  static const Interval _lineIntro = Interval(120 / 920, 820 / 920, curve: Cubic(0.65, 0, 0.35, 1));
  static const Interval _fillIntro = Interval(420 / 920, 1);

  /// A drag further than this above the graph, or below it, removes the point on release.
  static const double _removeAbove = 28;
  static const double _removeBelow = 10;

  /// A touch this close to a point picks it.
  static const double _hitRadius = 26;

  /// The graph's labels may grow with the text size, up to this much.
  static const double _maxLabelScale = 1.3;
  static const double _labelFontSize = 11;

  late final AnimationController _morph = AnimationController.unbounded(vsync: this)
    ..addListener(_onMorphTick);
  late final AnimationController _intro = AnimationController(vsync: this, duration: _introLength);

  late List<double> _target;
  late List<double> _from;
  late List<double> _shown;
  bool _isDragging = false;
  int? _dragIndex;
  Offset _dragOffset = Offset.zero;

  /// The dragged point as it was before the drag.
  EqPoint? _dragStart;
  bool _isRemoving = false;

  /// The point a pinch began on: the page names the selected one only after its next frame.
  int? _pinchIndex;
  double? _pinchStartQ;
  double _pinchStartScale = 1;

  /// The bubble over the point being changed: worked out from the point as it is when drawn, so
  /// it never lags behind the finger.
  int _tooltipPoint = 0;
  String Function(EqPoint point)? _tooltip;

  @override
  void initState() {
    super.initState();
    _target = _targetOf(widget.sound);
    _from = _target;
    _shown = _target;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.isReduced(context)) {
      _intro.value = 1;
    } else if (!_intro.isAnimating && _intro.value == 0) {
      _intro.forward();
    }
  }

  @override
  void didUpdateWidget(EqCurveView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sound == widget.sound) return;
    final next = _targetOf(widget.sound);
    var biggest = 0.0;
    for (var i = 0; i < next.length; i++) {
      biggest = math.max(biggest, (next[i] - _target[i]).abs());
    }
    _target = next;
    if (_isDragging || biggest <= _morphFromDb || AppMotion.isReduced(context)) {
      _morph.stop();
      _shown = next;
      return;
    }
    _from = _shown;
    _morph.animateWith(SpringSimulation(AppMotion.equalizerCurve.description, 0, 1, 0));
  }

  static List<double> _targetOf(OutputSound sound) =>
      sound.isEqOn ? EqMath.curveOf(sound) : List.filled(EqMath.gridPointCount, 0);

  void _onMorphTick() {
    final progress = _morph.value;
    setState(() {
      _shown = [
        for (var i = 0; i < _target.length; i++) _from[i] + (_target[i] - _from[i]) * progress,
      ];
    });
  }

  @override
  void dispose() {
    _morph.dispose();
    _intro.dispose();
    super.dispose();
  }

  int? _hit(EqCurveGeometry geometry, Offset at) {
    int? best;
    var bestDistance = _hitRadius;
    for (final (index, point) in widget.sound.points.indexed) {
      final distance = (geometry.pointAt(point.frequencyHz, point.gainDb) - at).distance;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = index;
      }
    }
    return best;
  }

  void _onTapUp(EqCurveGeometry geometry, TapUpDetails details) {
    final at = details.localPosition;
    final hit = _hit(geometry, at);
    if (hit != null) {
      widget.gestures.onSelectPoint(hit);
    } else {
      widget.gestures.onTapEmpty(geometry.frequencyAt(at.dx), geometry.dbAt(at.dy));
    }
  }

  void _onScaleStart(EqCurveGeometry geometry, ScaleStartDetails details) {
    final hit = _hit(geometry, details.localFocalPoint);
    if (hit == null) return;
    final point = widget.sound.points[hit];
    _dragIndex = hit;
    _dragStart = point;
    _dragOffset = geometry.pointAt(point.frequencyHz, point.gainDb) - details.localFocalPoint;
    widget.gestures.onSelectPoint(hit);
    setState(() => _isDragging = true);
  }

  void _onScaleUpdate(EqCurveGeometry geometry, ScaleUpdateDetails details, SoundFormat format) {
    final index = _pinchIndex ?? _dragIndex ?? widget.selectedPoint;
    if (index == null || index >= widget.sound.points.length) return;
    final point = widget.sound.points[index];
    if (details.pointerCount >= 2) {
      // Pinch: wider when the fingers spread (design: Q × start distance / distance).
      if (_pinchStartQ == null) {
        _pinchIndex = index;
        _pinchStartQ = point.q;
        _pinchStartScale = details.scale;
      }
      final q = _pinchStartQ! * _pinchStartScale / details.scale;
      widget.gestures.onPointQ(index, q);
      _dragIndex = null;
      setState(() {
        _isDragging = true;
        final isWider = details.scale > _pinchStartScale;
        _tooltipPoint = index;
        _tooltip = (changed) => isWider
            ? format.l10n.soundPinchWider(format.q(changed.q))
            : format.l10n.soundPinchNarrower(format.q(changed.q));
      });
      return;
    }
    if (_dragIndex == null) return;
    final at = details.localFocalPoint + _dragOffset;
    final plot = geometry.plotRect;
    final isRemoving = at.dy < -_removeAbove || at.dy > geometry.size.height + _removeBelow;
    final hz = geometry.frequencyAt(at.dx.clamp(0, geometry.size.width));
    final db = geometry.dbAt(at.dy.clamp(plot.top, plot.bottom));
    widget.gestures.onMovePoint(index, hz, db);
    setState(() {
      _isRemoving = isRemoving;
      _tooltipPoint = index;
      _tooltip = (moved) => isRemoving
          ? format.l10n.soundReleaseToRemove
          : format.l10n.soundPointTooltip(
              format.frequency(moved.frequencyHz),
              format.db(moved.gainDb),
            );
    });
  }

  void _onScaleEnd() {
    final index = _dragIndex;
    if (_isRemoving && index != null) {
      // Off the graph it stood at the edge: first back to its place, where Undo puts it again.
      if (_dragStart case final start?) {
        widget.gestures.onMovePoint(index, start.frequencyHz, start.gainDb);
      }
      widget.gestures.onRemovePoint(index);
    }
    setState(() {
      _isDragging = false;
      _isRemoving = false;
      _dragIndex = null;
      _dragStart = null;
      _pinchIndex = null;
      _pinchStartQ = null;
      _pinchStartScale = 1;
      _tooltip = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = SoundFormat(l10n);
    final colors = context.colors;
    final labelScale = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _maxLabelScale);
    final labelStyle = Theme.of(context).textTheme.labelSmall!.copyWith(
      fontSize: labelScale.scale(_labelFontSize),
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: colors.onSurfaceVariant,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final style = EqCurveStyle(
      line: SoundAccentScope.of(context),
      muted: colors.onSurfaceVariant,
      grid: colors.outlineVariant,
      error: colors.error,
      card: colors.surfaceContainer,
      correction: colors.onSurface,
      labelStyle: labelStyle,
      axisLabels: _axisLabels(l10n),
      levelLabels: [
        (12, format.signed(12, isWhole: true)),
        (0, l10n.soundAxisZero),
        (-12, format.signed(-12, isWhole: true)),
      ],
      hertzLabel: l10n.soundAxisHertz,
      distortsLabel: l10n.soundDistortsAbove,
      headroomLabel: l10n.soundHeadroom,
    );
    final sound = widget.sound;
    final selected = widget.selectedPoint;
    final isAdvanced = widget.isAdvanced;
    final height = isAdvanced ? EqCurveGeometry.advancedHeight : EqCurveGeometry.simpleHeight;
    return AnimatedContainer(
      duration: AppMotion.isReduced(context) ? Duration.zero : AppMotion.standard.settleDuration,
      curve: AppMotion.standard.curve,
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final geometry = EqCurveGeometry(constraints.biggest);
          final painter = AnimatedBuilder(
            animation: _intro,
            builder: (context, _) => CustomPaint(
              size: constraints.biggest,
              painter: EqCurvePainter(
                style: style,
                frame: EqCurveFrame(
                  curve: _shown,
                  ghost: sound.isEqOn ? null : EqMath.curveOf(sound),
                  autoEqCurve: isAdvanced && sound.isEqOn && sound.hasAutoEq
                      ? EqMath.response(sound.autoEqFilters)
                      : null,
                  bandCurve:
                      isAdvanced &&
                          sound.isEqOn &&
                          selected != null &&
                          selected < sound.points.length
                      ? EqMath.response([EqMath.peakOf(sound.points[selected])])
                      : null,
                  preampDb: EqMath.preampOf(sound),
                  isEqOn: sound.isEqOn,
                  isAdvanced: isAdvanced,
                  isPreampAuto: sound.isPreampAuto,
                  lineProgress: _lineIntro.transform(_intro.value),
                  fillOpacity: _fillIntro.transform(_intro.value),
                ),
              ),
            ),
          );
          if (!isAdvanced) return ExcludeSemantics(child: painter);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                gestures: {
                  TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                    () => TapGestureRecognizer(debugOwner: this),
                    (tap) => tap.onTapUp = (details) => _onTapUp(geometry, details),
                  ),
                  _PointScaleRecognizer:
                      GestureRecognizerFactoryWithHandlers<_PointScaleRecognizer>(
                        () => _PointScaleRecognizer(debugOwner: this),
                        (scale) {
                          scale.isOnPoint = (at) => _hit(geometry, at) != null;
                          scale.onStart = (details) => _onScaleStart(geometry, details);
                          scale.onUpdate = (details) => _onScaleUpdate(geometry, details, format);
                          scale.onEnd = (_) => _onScaleEnd();
                        },
                      ),
                },
                child: ExcludeSemantics(child: painter),
              ),
              for (final (index, point) in sound.points.indexed)
                EqPointDot(
                  key: ValueKey(index),
                  center: geometry.pointAt(point.frequencyHz, point.gainDb),
                  label: l10n.soundPointLabel(index + 1, format.point(point)),
                  isEqOn: sound.isEqOn,
                  isSelected: index == selected,
                  isRemoving: _isRemoving && index == _dragIndex,
                  isDragging: _isDragging,
                  onTap: () => widget.gestures.onSelectPoint(index),
                  onIncrease: () => widget.gestures.onPointGainStep(index, 1),
                  onDecrease: () => widget.gestures.onPointGainStep(index, -1),
                ),
              if (_tooltip case final tooltip?)
                if (sound.points.elementAtOrNull(_tooltipPoint) case final point?)
                  _Tooltip(
                    text: tooltip(point),
                    at: geometry.pointAt(point.frequencyHz, point.gainDb),
                    width: constraints.maxWidth,
                    isRemoving: _isRemoving,
                  ),
            ],
          );
        },
      ),
    );
  }

  static List<(double, String)> _axisLabels(AppLocalizations l10n) => [
    (31.25, '31'),
    (62.5, '63'),
    (125, '125'),
    (250, '250'),
    (500, '500'),
    (1000, l10n.soundAxisKilohertz('1')),
    (2000, l10n.soundAxisKilohertz('2')),
    (4000, l10n.soundAxisKilohertz('4')),
    (8000, l10n.soundAxisKilohertz('8')),
    (16000, l10n.soundAxisKilohertz('16')),
  ];
}

/// The graph's drag and pinch. A touch that lands on a point wins at once (review R2-E01): the
/// Sound page scrolls up and down, and its drag would otherwise take a slow vertical drag of a
/// point before this recognizer saw enough movement. Touches elsewhere still let the page scroll.
class _PointScaleRecognizer extends ScaleGestureRecognizer {
  _PointScaleRecognizer({super.debugOwner});

  bool Function(Offset localPosition) isOnPoint = _never;

  static bool _never(Offset _) => false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (isOnPoint(event.localPosition)) resolve(GestureDisposition.accepted);
  }
}

/// "1.8 kHz · +2.5 dB" over the dragged point, or "Release to remove" in red.
class _Tooltip extends StatelessWidget {
  const _Tooltip({
    required this.text,
    required this.at,
    required this.width,
    required this.isRemoving,
  });

  static const double _keepFromEdge = 56;
  static const double _lift = 48;

  final String text;
  final Offset at;
  final double width;
  final bool isRemoving;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final x = at.dx.clamp(_keepFromEdge, math.max(_keepFromEdge, width - _keepFromEdge)).toDouble();
    return Positioned(
      left: x,
      top: at.dy - _lift,
      child: FractionalTranslation(
        translation: const Offset(-0.5, 0),
        child: IgnorePointer(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isRemoving ? colors.error : colors.inverseSurface,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              text,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: isRemoving ? colors.onError : colors.onInverseSurface,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
