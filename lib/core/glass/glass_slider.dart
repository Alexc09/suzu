import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import 'glass_engine.dart';
import 'glass_lens.dart';
import 'glass_paint.dart';
import 'glass_scope.dart';
import 'glass_values.dart';
import 'slider_as_one_part.dart';

/// The app's slider: a 6 high line with a drop that turns into clear glass while it is dragged.
/// Built on Flutter's [Slider], so dragging, tapping, keys and the screen reader work as usual.
/// The drop's centre stops 14 dp from each end of the widget.
class GlassSlider extends StatefulWidget {
  const GlassSlider({
    super.key,
    this.label,
    required this.value,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.fillFrom,
    this.ink,
    this.surface,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.semanticFormatterCallback,
  }) : isSongLength = false;

  /// Now playing's song length bar: the drop's centre is the exact place in the song, so the line ends
  /// where the drop's centre does, and the dragged drop is 2 dp lower.
  const GlassSlider.songLength({
    super.key,
    required this.label,
    required this.value,
    this.min = 0,
    this.max = 1,
    this.surface,
    required this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    required this.semanticFormatterCallback,
  }) : isSongLength = true,
       divisions = null,
       fillFrom = null,
       ink = null;

  /// The screen reader's name for the slider ("Bass"): name, value and moves are then one part.
  final String? label;
  final double value;
  final double min;
  final double max;
  final int? divisions;

  /// The value the coloured part starts at ("0 dB"). Null fills from the start of the line.
  final double? fillFrom;

  /// The colour of the drop and the filled part. Null uses primary.
  final Color? ink;

  /// The colour the slider lies on. Null uses the page colour.
  final Color? surface;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final String Function(double value)? semanticFormatterCallback;
  final bool isSongLength;

  @override
  State<GlassSlider> createState() => _GlassSliderState();
}

class _GlassSliderState extends State<GlassSlider> with SingleTickerProviderStateMixin {
  late final _Swell _swell = _Swell(this);
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    _swell.dispose();
    super.dispose();
  }

  void _onChangeStart(double value) {
    _swell.to(1, context);
    widget.onChangeStart?.call(value);
  }

  void _onChangeEnd(double value) {
    _swell.to(0, context);
    widget.onChangeEnd?.call(value);
  }

  /// As Flutter's slider says a value without words of its own.
  String _percent(double value) =>
      '${((value - widget.min) / (widget.max - widget.min) * 100).round()}%';

  Widget _asOnePart(String label, Widget slider) => SliderAsOnePart(
    label: label,
    value: widget.value,
    min: widget.min,
    max: widget.max,
    divisions: widget.divisions,
    valueText: widget.semanticFormatterCallback ?? _percent,
    focusNode: _focusNode,
    onMove: widget.onChanged == null
        ? null
        : (value) {
            _onChangeStart(widget.value);
            widget.onChanged!(value);
            _onChangeEnd(value);
          },
    child: slider,
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _swell.controller,
    builder: (context, _) {
      final fillFrom = widget.fillFrom;
      final label = widget.label;
      final painting = _SliderPainting.of(
        context,
        swell: _swell.controller.value,
        ink: widget.ink,
        surface: widget.surface,
        isSongLength: widget.isSongLength,
        isEnabled: widget.onChanged != null,
        fillFromShare: fillFrom == null
            ? null
            : (fillFrom - widget.min) / (widget.max - widget.min),
      );
      return SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: GlassSliderValues.lineHeight,
          trackShape: _LineShape(painting),
          thumbShape: _DropShape(painting),
          overlayShape: SliderComponentShape.noOverlay,
          tickMarkShape: SliderTickMarkShape.noTickMark,
          showValueIndicator: ShowValueIndicator.never,
        ),
        child: label == null ? _slider() : _asOnePart(label, _slider()),
      );
    },
  );

  Widget _slider() => _OwnOverlay(
    child: Slider(
      focusNode: _focusNode,
      value: widget.value,
      min: widget.min,
      max: widget.max,
      divisions: widget.divisions,
      padding: EdgeInsets.zero,
      semanticFormatterCallback: widget.semanticFormatterCallback,
      onChanged: widget.onChanged,
      onChangeStart: _onChangeStart,
      onChangeEnd: _onChangeEnd,
    ),
  );
}

/// [GlassSlider] with two drops, for a range (the filter sheet). Built on Flutter's [RangeSlider].
class GlassRangeSlider extends StatefulWidget {
  const GlassRangeSlider({
    super.key,
    required this.values,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.surface,
    required this.onChanged,
    this.onChangeEnd,
    this.semanticFormatterCallback,
  });

  final RangeValues values;
  final double min;
  final double max;
  final int? divisions;
  final Color? surface;
  final ValueChanged<RangeValues>? onChanged;
  final ValueChanged<RangeValues>? onChangeEnd;
  final String Function(double value)? semanticFormatterCallback;

  @override
  State<GlassRangeSlider> createState() => _GlassRangeSliderState();
}

class _GlassRangeSliderState extends State<GlassRangeSlider> with SingleTickerProviderStateMixin {
  late final _Swell _swell = _Swell(this);

  /// The drop under the finger, or the last one that was.
  Thumb? _held;

  @override
  void dispose() {
    _swell.dispose();
    super.dispose();
  }

  Thumb _movedThumb(RangeValues values) =>
      values.end != widget.values.end && values.start == widget.values.start
      ? Thumb.end
      : Thumb.start;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _swell.controller,
    builder: (context, _) {
      final painting = _SliderPainting.of(
        context,
        swell: _swell.controller.value,
        surface: widget.surface,
        isEnabled: widget.onChanged != null,
        heldThumb: _held,
      );
      return SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: GlassSliderValues.lineHeight,
          rangeTrackShape: _RangeLineShape(painting),
          rangeThumbShape: _RangeDropShape(painting),
          overlayShape: SliderComponentShape.noOverlay,
          rangeTickMarkShape: const RoundRangeSliderTickMarkShape(tickMarkRadius: 0),
          showValueIndicator: ShowValueIndicator.never,
        ),
        child: _OwnOverlay(
          child: RangeSlider(
            values: widget.values,
            min: widget.min,
            max: widget.max,
            divisions: widget.divisions,
            padding: EdgeInsets.zero,
            semanticFormatterCallback: widget.semanticFormatterCallback,
            onChanged: widget.onChanged == null
                ? null
                : (values) {
                    if (_swell.target == 0) {
                      _held = _movedThumb(values);
                      _swell.to(1, context);
                    }
                    widget.onChanged!(values);
                  },
            onChangeEnd: (values) {
              _swell.to(0, context);
              widget.onChangeEnd?.call(values);
            },
          ),
        ),
      );
    },
  );
}

/// The slider's height, and an [Overlay] of its own. Flutter's sliders always keep a value bubble in
/// the nearest overlay, also when it is switched off. In the page's overlay the screen reader's part
/// for it is sent while a slider that fades in is not there yet, and on iPhone that empties the whole
/// app for VoiceOver until a restart (flutter/flutter#194541). Here both come and go together.
/// Can go once the app's Flutter has flutter/flutter#198077 (merged for 3.50).
class _OwnOverlay extends StatelessWidget {
  const _OwnOverlay({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSizes.minTouchTarget,
    child: Overlay.wrap(clipBehavior: Clip.none, child: child),
  );
}

/// The drop growing under the finger, and shrinking back.
class _Swell {
  _Swell(TickerProvider vsync) : controller = AnimationController.unbounded(vsync: vsync, value: 0);

  final AnimationController controller;
  double target = 0;

  void to(double target, BuildContext context) {
    this.target = target;
    if (AppMotion.isReduced(context)) {
      controller.value = target;
      return;
    }
    controller.animateWith(
      SpringSimulation(AppMotion.bouncy.description, controller.value, target, controller.velocity),
    );
  }

  void dispose() => controller.dispose();
}

/// What the line and the drops are drawn with. Flutter's slider paints the line first; it leaves the
/// [_bar] here for the drop that bends it.
class _SliderPainting {
  _SliderPainting({
    required this.swell,
    required this.ink,
    required this.surface,
    required this.line,
    required this.controls,
    required this.programs,
    required this.pixelRatio,
    required this.isSongLength,
    required this.fillFromShare,
    required this.heldThumb,
  });

  factory _SliderPainting.of(
    BuildContext context, {
    required double swell,
    required bool isEnabled,
    Color? ink,
    Color? surface,
    bool isSongLength = false,
    double? fillFromShare,
    Thumb? heldThumb,
  }) {
    final controls = GlassControlColors.of(context);
    final colors = controls.colors;
    const disabledAlpha = 0.38;
    return _SliderPainting(
      swell: swell,
      ink: isEnabled
          ? ink ?? colors.primary
          : Color.alphaBlend(
              colors.onSurface.withValues(alpha: disabledAlpha),
              surface ?? colors.surface,
            ),
      surface: surface ?? colors.surface,
      line: colors.onSurface.withValues(alpha: isSongLength ? 0.16 : 0.14),
      controls: controls,
      programs: GlassHost.programsOf(context),
      pixelRatio: MediaQuery.devicePixelRatioOf(context),
      isSongLength: isSongLength,
      fillFromShare: fillFromShare,
      heldThumb: heldThumb,
    );
  }

  final double swell;
  final Color ink;
  final Color surface;
  final Color line;
  final GlassControlColors controls;
  final GlassPrograms? programs;
  final double pixelRatio;
  final bool isSongLength;
  final double? fillFromShare;
  final Thumb? heldThumb;
  late GlassBar _bar;

  static const double _endRoom = 14;

  GlassLensValues get _lens => isSongLength ? GlassLensValues.songLength : GlassLensValues.slider;

  double _swellOf(Thumb? thumb) => thumb == heldThumb ? swell : 0;

  bool _isLens(Thumb? thumb) => programs != null && _swellOf(thumb) >= 0.01;

  Rect _dropBox(Offset center, Thumb? thumb) {
    final share = _swellOf(thumb);
    const rest = GlassSliderValues.drop;
    return Rect.fromCenter(
      center: center,
      width: math.max(0, rest.width + (_lens.size.width - rest.width) * share),
      height: math.max(0, rest.height + (_lens.size.height - rest.height) * share),
    );
  }

  /// [track] runs from the first to the last place of a drop's centre.
  void paintLine(
    Canvas canvas,
    Rect track, {
    required double fillFrom,
    required double fillTo,
    required Map<Thumb?, Offset> drops,
  }) {
    _bar = GlassBar(
      box: isSongLength
          ? track
          : Rect.fromLTRB(track.left - _endRoom, track.top, track.right + _endRoom, track.bottom),
      color: line,
      fillFrom: math.min(fillFrom, fillTo),
      fillTo: math.max(fillFrom, fillTo),
      fillColor: ink,
    );
    _bar.paint(
      canvas,
      lenses: [
        for (final MapEntry(key: thumb, value: center) in drops.entries)
          if (_isLens(thumb)) _dropBox(center, thumb),
      ],
    );
  }

  void paintDrop(Canvas canvas, Offset center, {Thumb? thumb}) {
    final box = _dropBox(center, thumb);
    final programs = this.programs;
    if (programs == null) return GlassDropLook.solid(ink).paint(canvas, box);
    final clearness = _swellOf(thumb).clamp(0.0, 1.0);
    if (_isLens(thumb)) {
      paintGlassLens(
        canvas,
        programs: programs,
        bar: _bar,
        lens: box,
        values: _lens,
        look: _clearLook.faded(clearness),
        surface: surface,
        pixelRatio: pixelRatio,
      );
    }
    if (clearness < 1) _restLook.faded(1 - clearness).paint(canvas, box);
  }

  /// Light from above: 42% white over the ink, gone at 62% of the height.
  GlassDropLook get _restLook => GlassDropLook(
    top: Color.alphaBlend(const Color(0x6BFFFFFF), ink),
    bottom: ink,
    gradientEnd: 0.62,
    topLight: controls.tone.edgeLightColor,
    edgeLight: controls.tone.edgeLightColor,
    shadows: GlassDropLook.lift,
  );

  GlassDropLook get _clearLook {
    final fill = ink.withValues(alpha: isSongLength ? 0.12 : 0.10);
    return GlassDropLook(
      top: fill,
      bottom: fill,
      ring: isSongLength ? null : controls.lensRing,
      topLight: controls.tone.topLightColor,
      edgeLight: controls.tone.edgeLightColor,
      hasGlow: true,
      shadows: GlassDropLook.lift,
      hairline: isSongLength ? controls.tone.hairline(controls.colors) : null,
    );
  }
}

/// Where a drop's centre can be: up to [_SliderPainting._endRoom] from each end of the slider.
Rect _dropTrack(RenderBox slider, Offset offset) => Rect.fromLTWH(
  offset.dx + _SliderPainting._endRoom,
  offset.dy + (slider.size.height - GlassSliderValues.lineHeight) / 2,
  math.max(0, slider.size.width - 2 * _SliderPainting._endRoom),
  GlassSliderValues.lineHeight,
);

class _LineShape extends SliderTrackShape {
  const _LineShape(this.painting);

  final _SliderPainting painting;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) => _dropTrack(parentBox, offset);

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
  }) {
    final track = _dropTrack(parentBox, offset);
    final isLtr = textDirection == TextDirection.ltr;
    final share = painting.fillFromShare;
    final room = painting.isSongLength ? 0.0 : _SliderPainting._endRoom;
    final double fillFrom;
    if (share == null) {
      fillFrom = isLtr ? track.left - room : track.right + room;
    } else {
      fillFrom = isLtr ? track.left + share * track.width : track.right - share * track.width;
    }
    painting.paintLine(
      context.canvas,
      track,
      fillFrom: fillFrom,
      fillTo: thumbCenter.dx,
      drops: {null: thumbCenter},
    );
  }
}

class _DropShape extends SliderComponentShape {
  const _DropShape(this.painting);

  final _SliderPainting painting;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => GlassSliderValues.drop;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) => painting.paintDrop(context.canvas, center);
}

class _RangeLineShape extends RangeSliderTrackShape {
  const _RangeLineShape(this.painting);

  final _SliderPainting painting;

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) => _dropTrack(parentBox, offset);

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required Offset startThumbCenter,
    required Offset endThumbCenter,
    bool isEnabled = false,
    bool isDiscrete = false,
    required TextDirection textDirection,
    double additionalActiveTrackHeight = 2,
  }) => painting.paintLine(
    context.canvas,
    _dropTrack(parentBox, offset),
    fillFrom: startThumbCenter.dx,
    fillTo: endThumbCenter.dx,
    drops: {Thumb.start: startThumbCenter, Thumb.end: endThumbCenter},
  );
}

class _RangeDropShape extends RangeSliderThumbShape {
  const _RangeDropShape(this.painting);

  final _SliderPainting painting;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) => GlassSliderValues.drop;

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    bool? isOnTop,
    required SliderThemeData sliderTheme,
    TextDirection? textDirection,
    Thumb? thumb,
    bool? isPressed,
  }) => painting.paintDrop(context.canvas, center, thumb: thumb);
}
