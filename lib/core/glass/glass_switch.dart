import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import 'glass_drop.dart';
import 'glass_engine.dart';
import 'glass_lens.dart';
import 'glass_paint.dart';
import 'glass_scope.dart';
import 'glass_values.dart';

/// The app's switch: a 60 × 32 track in a 48 high touch area. The drop turns into clear glass while it
/// is held or on its way; at rest it is plain paint.
class GlassSwitch extends StatefulWidget {
  const GlassSwitch({super.key, required this.value, required this.onChanged, this.surface});

  final bool value;

  /// Null turns the switch off for touches and greys it.
  final ValueChanged<bool>? onChanged;

  /// The colour the switch lies on. Null uses the page colour.
  final Color? surface;

  @override
  State<GlassSwitch> createState() => _GlassSwitchState();
}

class _GlassSwitchState extends State<GlassSwitch> with TickerProviderStateMixin {
  late final AnimationController _journey = AnimationController(
    vsync: this,
    duration: GlassDropMotion.duration,
    value: 1,
  );
  late final AnimationController _swell = AnimationController.unbounded(vsync: this, value: 0);
  late final AnimationController _track = AnimationController(
    vsync: this,
    duration: GlassSwitchValues.trackColorChange,
    value: widget.value ? 1 : 0,
  );
  late Rect _from = _dropAt(widget.value);
  Timer? _swellTimer;

  static const double _disabledOpacity = 0.38;

  static Rect _dropAt(bool isOn) =>
      Offset(
        GlassSwitchValues.inset + (isOn ? GlassSwitchValues.travel : 0),
        GlassSwitchValues.inset,
      ) &
      GlassSwitchValues.drop;

  @override
  void didUpdateWidget(GlassSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value == oldWidget.value) return;
    if (AppMotion.isReduced(context)) {
      _journey.value = 1;
      _track.value = widget.value ? 1 : 0;
      return;
    }
    _from = glassDropOnItsWay(_from, _dropAt(oldWidget.value), _journey.value);
    _journey.forward(from: 0);
    _track.animateTo(widget.value ? 1 : 0);
    _swellTo(1);
    _swellTimer = Timer(GlassSwitchValues.swollenAfterChange, () => _swellTo(0));
  }

  void _swellTo(double target) {
    _swellTimer?.cancel();
    _swell.animateWith(
      SpringSimulation(AppMotion.bouncy.description, _swell.value, target, _swell.velocity),
    );
  }

  void _onPressed(bool isPressed) {
    if (AppMotion.isReduced(context)) return;
    _swellTimer?.cancel();
    if (isPressed) {
      _swellTimer = Timer(GlassSwitchValues.holdBeforeSwell, () => _swellTo(1));
    } else {
      // A change that follows right now keeps it swollen for longer.
      _swellTimer = Timer(const Duration(milliseconds: 60), () => _swellTo(0));
    }
  }

  @override
  void dispose() {
    _swellTimer?.cancel();
    _journey.dispose();
    _swell.dispose();
    _track.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onChanged = widget.onChanged;
    return Semantics(
      toggled: widget.value,
      enabled: onChanged != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          highlightColor: Colors.transparent,
          onTap: onChanged == null ? null : () => onChanged(!widget.value),
          onHighlightChanged: _onPressed,
          child: SizedBox(
            width: GlassSwitchValues.track.width,
            height: AppSizes.minTouchTarget,
            child: Center(
              child: Opacity(
                opacity: onChanged == null ? _disabledOpacity : 1,
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: GlassSwitchValues.track,
                    painter: _SwitchPainter(
                      state: this,
                      controls: GlassControlColors.of(context),
                      programs: GlassHost.programsOf(context),
                      surface: widget.surface ?? Theme.of(context).colorScheme.surface,
                      pixelRatio: MediaQuery.devicePixelRatioOf(context),
                      isRtl: Directionality.of(context) == TextDirection.rtl,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  _SwitchPainter({
    required this.state,
    required this.controls,
    required this.programs,
    required this.surface,
    required this.pixelRatio,
    required this.isRtl,
  }) : super(repaint: Listenable.merge([state._journey, state._swell, state._track]));

  final _GlassSwitchState state;
  final GlassControlColors controls;
  final GlassPrograms? programs;
  final Color surface;
  final double pixelRatio;
  final bool isRtl;

  @override
  void paint(Canvas canvas, Size size) {
    final programs = this.programs;
    final swell = state._swell.value;
    var drop = glassDropOnItsWay(
      state._from,
      _GlassSwitchState._dropAt(state.widget.value),
      state._journey.value,
    );
    if (isRtl) {
      drop = Rect.fromLTWH(size.width - drop.right, drop.top, drop.width, drop.height);
    }
    final bar = GlassBar(
      box: Offset.zero & size,
      color: _trackColor(isGlass: programs != null),
    );
    if (programs == null) {
      bar.paint(canvas);
      _solidLook.paint(canvas, drop.inflate(GlassSwitchValues.solidPressedGrowth * swell));
      return;
    }
    const lensSize = GlassLensValues.toggle;
    final lens = Rect.fromCenter(
      center: drop.center,
      width: drop.width + (lensSize.size.width - GlassSwitchValues.drop.width) * swell,
      height: drop.height + (lensSize.size.height - GlassSwitchValues.drop.height) * swell,
    );
    final clearness = swell.clamp(0.0, 1.0);
    if (clearness < 0.01) {
      bar.paint(canvas);
      _restLook.paint(canvas, lens);
      return;
    }
    bar.paint(canvas, lenses: [lens]);
    paintGlassLens(
      canvas,
      programs: programs,
      bar: bar,
      lens: lens,
      values: lensSize,
      look: _clearLook.faded(clearness),
      surface: surface,
      pixelRatio: pixelRatio,
    );
    if (clearness < 1) _restLook.faded(1 - clearness).paint(canvas, lens);
  }

  Color _trackColor({required bool isGlass}) => Color.lerp(
    isGlass ? controls.switchOff : controls.switchOffSolid,
    controls.colors.primary,
    state._track.value,
  )!;

  GlassDropLook get _solidLook => state.widget.value
      ? GlassDropLook.solid(controls.colors.onPrimary)
      : GlassDropLook.solid(
          controls.colors.surface,
          ring: controls.colors.onSurfaceVariant,
          ringWidth: 2,
        );

  GlassDropLook get _restLook {
    final tone = controls.tone;
    if (state.widget.value) {
      final ink = controls.colors.onPrimary;
      return GlassDropLook(
        top: ink,
        bottom: ink.withValues(alpha: 0.82),
        ring: ink.withValues(alpha: 0.7),
        topLight: tone.topLightColor,
        edgeLight: tone.edgeLightColor,
        shadows: GlassDropLook.lift,
      );
    }
    final page = controls.colors.surface;
    return GlassDropLook(
      top: page.withValues(alpha: 0.92),
      bottom: page.withValues(alpha: 0.58),
      ring: controls.switchRing,
      ringWidth: 1.5,
      shadows: GlassDropLook.lift,
    );
  }

  GlassDropLook get _clearLook => GlassDropLook(
    top: controls.clearSwitchDrop,
    bottom: controls.clearSwitchDrop,
    ring: controls.lensRing,
    topLight: controls.tone.topLightColor,
    edgeLight: controls.tone.edgeLightColor,
    hasGlow: true,
    shadows: GlassDropLook.lift,
  );

  @override
  bool shouldRepaint(_SwitchPainter old) => true;
}
