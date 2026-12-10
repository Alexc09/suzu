import 'dart:math' as math;

import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/speed_pitch/value_slider.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/config/tuning.dart';
import '../../../data/providers.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../platform/models.dart';
import '../../../shared/effects/effects_wording.dart';
import '../sound_styles.dart';
import 'effect_settings_control.dart';
import 'effect_settings_wording.dart';
import 'effects_bar.dart';

/// One effect's own settings, open in place below its tile's row at the width of the tiles (design
/// §1j part 8): "Lo-fi settings" with "Standard sound", a note for some, then a slider, a row of
/// choices or a switch for each setting. A small arrow points at the tile's control. On opening, the
/// sheet scrolls to show as much as it can while the tile stays in sight.
class EffectSettingsPanel extends ConsumerStatefulWidget {
  const EffectSettingsPanel({
    super.key,
    required this.effect,
    required this.column,
    required this.columns,
    required this.gap,
    required this.rowKey,
  });

  final SoundEffect effect;

  /// The tile's place in its row, from the start side, of [columns]. Reverb fills its row: 0 of 1.
  final int column;
  final int columns;

  /// Between the tiles of a row.
  final double gap;

  /// The row of the tile, kept in sight.
  final GlobalKey rowKey;

  /// Above the panel, besides the gap between rows.
  static const double topMargin = 4;
  static const double radius = 20;
  static const double _arrowHeight = 7;
  static const double _outlineOpacity = 0.45;
  static const double _groundShare = 0.05;

  /// The panel's ground: a touch of the text colour over the cards' colour.
  static Color groundOf(BuildContext context) => Color.alphaBlend(
    context.colors.onSurface.withValues(alpha: _groundShare),
    context.colors.surfaceContainer,
  );

  static Color lineOf(BuildContext context) =>
      context.colors.outline.withValues(alpha: _outlineOpacity);

  @override
  ConsumerState<EffectSettingsPanel> createState() => _EffectSettingsPanelState();
}

class _EffectSettingsPanelState extends ConsumerState<EffectSettingsPanel> {
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12);

  /// "Standard sound" reaches this far into the side padding, as a text button does.
  static const double _buttonIntoPadding = 12;
  static const double _dimmedOpacity = 0.45;

  /// Space left below the panel, and above the tile, when the sheet scrolls.
  static const double _belowPanel = 16;
  static const double _aboveTile = 8;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _keepTileInSight());
  }

  /// Shows as much of the panel as fits, but never scrolls the tile out at the top (under the bar
  /// that stays there while something is set).
  void _keepTileInSight() {
    if (!mounted) return;
    final scrollable = Scrollable.maybeOf(context);
    final panel = context.findRenderObject();
    final row = widget.rowKey.currentContext?.findRenderObject();
    final view = scrollable?.context.findRenderObject();
    if (scrollable == null || panel is! RenderBox || row is! RenderBox || view is! RenderBox) {
      return;
    }
    final position = scrollable.position;
    final viewRect = view.localToGlobal(Offset.zero) & view.size;
    var top = viewRect.top;
    final bar = const GlobalObjectKey(EffectsBar).currentContext;
    final isBarPinned =
        ref.read(effectsSummaryProvider).isAnySet &&
        bar != null &&
        Scrollable.maybeOf(bar)?.position == position;
    if (isBarPinned) top += (bar.findRenderObject()! as RenderBox).size.height;
    final panelBottom = panel.localToGlobal(Offset(0, panel.size.height)).dy;
    final rowTop = row.localToGlobal(Offset.zero).dy;
    // Negative: the tile is above the view, as when open settings above it closed.
    final tileRoom = rowTop - top - _aboveTile;
    final by = tileRoom < 0
        ? tileRoom
        : math.min(panelBottom - viewRect.bottom + _belowPanel, tileRoom);
    if (by.abs() < precisionErrorTolerance || (by < 0 && tileRoom >= 0)) return;
    final to = (position.pixels + by).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (AppMotion.isReduced(context)) {
      position.jumpTo(to);
    } else {
      position.animateTo(
        to,
        duration: AppMotion.effectSettingsOpen,
        curve: AppMotion.effectChangeCurve,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wording = EffectSettingWording(l10n);
    final colors = context.colors;
    final effect = widget.effect;
    final note = wording.noteOf(effect);
    final setBy = _setByOf(effect);
    final ground = EffectSettingsPanel.groundOf(context);
    final settings = effect.settings;
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: _padding.start,
            end: _padding.end - _buttonIntoPadding,
          ),
          child: _Header(effect: effect, dimmedOpacity: _dimmedOpacity),
        ),
        Padding(
          padding: _padding.copyWith(top: 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (setBy != null)
                Text(
                  l10n.effectsSetBy(EffectsWording(l10n).readyMadeName(setBy.id)),
                  style: AppEffectsText.settingsNote.copyWith(color: colors.onSurfaceVariant),
                ),
              if (note != null)
                Text(
                  note,
                  style: AppEffectsText.settingsNote.copyWith(color: colors.onSurfaceVariant),
                ),
              for (final (index, setting) in settings.indexed) ...[
                if (index > 0 && _hasLineBetween(settings[index - 1], setting))
                  _Line(color: EffectSettingsPanel.lineOf(context)),
                switch (EffectSettingWording.kindOf(setting)) {
                  EffectSettingKind.slider => _SettingSlider(setting: setting, surface: ground),
                  EffectSettingKind.choice => _SettingChoice(setting: setting),
                  EffectSettingKind.toggle => _SettingToggle(setting: setting),
                },
              ],
            ],
          ),
        ),
      ],
    );
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return Padding(
      padding: const EdgeInsets.only(top: EffectSettingsPanel.topMargin),
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        child: _Grow(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final tileWidth = (width - (widget.columns - 1) * widget.gap) / widget.columns;
              final tileEnd = (widget.column + 1) * tileWidth + widget.column * widget.gap;
              final fromStart = tileEnd - EffectSettingsControl.middleFromEnd;
              return CustomPaint(
                painter: _PanelPainter(
                  ground: ground,
                  line: EffectSettingsPanel.lineOf(context),
                  arrowAt: isRtl ? width - fromStart : fromStart,
                ),
                child: body,
              );
            },
          ),
        ),
      ),
    );
  }

  /// The picked ready-made sound, while it switches [effect] on and so set its settings.
  ReadyMadeSound? _setByOf(SoundEffect effect) {
    final pickedId = ref.watch(effectsSummaryProvider.select((summary) => summary.pickedId));
    final picked = ref.watch(
      tuningProvider.select((tuning) => tuning.effects.readyMadeOf(pickedId)),
    );
    return picked != null && picked.uses(effect) ? picked : null;
  }

  /// A line between a row of choices or a switch and what comes next; sliders follow each other
  /// without one.
  static bool _hasLineBetween(EffectSetting before, EffectSetting after) =>
      EffectSettingWording.kindOf(before) != EffectSettingKind.slider ||
      EffectSettingWording.kindOf(after) != EffectSettingKind.slider;
}

/// The panel grows open from the top, at once under reduced motion.
class _Grow extends StatelessWidget {
  const _Grow({required this.child});

  final Widget child;

  static const double _startScale = 0.92;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: AppMotion.isReduced(context) ? 1 : 0, end: 1),
    duration: AppMotion.effectSettingsOpen,
    curve: AppMotion.effectChangeCurve,
    child: child,
    builder: (context, shown, child) => Opacity(
      opacity: shown,
      child: Transform(
        alignment: Alignment.topCenter,
        transform: Matrix4.diagonal3Values(1, _startScale + (1 - _startScale) * shown, 1),
        child: child,
      ),
    ),
  );
}

/// "Lo-fi settings" and "Standard sound", which is dimmed while the settings are the standard.
class _Header extends ConsumerWidget {
  const _Header({required this.effect, required this.dimmedOpacity});

  final SoundEffect effect;
  final double dimmedOpacity;

  static const double _iconSize = 20;
  static const double _gap = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isChanged = ref.watch(effectsProvider.select((state) => state.hasOwnSettings(effect)));
    // Side by side while both fit; with large text, "Standard sound" goes under the heading.
    return OverflowBar(
      spacing: _gap,
      alignment: MainAxisAlignment.spaceBetween,
      overflowAlignment: OverflowBarAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            child: Semantics(
              container: true,
              header: true,
              child: Text(
                l10n.effectsSettingsOf(EffectsWording(l10n).nameOf(effect)),
                style: AppEffectsText.settingsTitle.copyWith(color: colors.onSurface),
              ),
            ),
          ),
        ),
        Opacity(
          opacity: isChanged ? 1 : dimmedOpacity,
          child: TextButton.icon(
            onPressed: isChanged
                ? () => ref.read(effectsProvider.notifier).resetSettings(effect)
                : null,
            icon: const Icon(AppIcons.restartAlt, size: _iconSize),
            label: Text(l10n.effectsStandardSound),
            style: ButtonStyle(
              foregroundColor: WidgetStatePropertyAll(colors.primary),
              iconColor: WidgetStatePropertyAll(colors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.color});

  final Color color;

  static const double _above = 8;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _above),
    child: Divider(height: 1, thickness: 1, color: color),
  );
}

/// The value [setting] plays with, kept up to date.
double _watchValue(WidgetRef ref, EffectSetting setting) {
  ref.watch(
    effectsProvider.select((state) => (state.effects.settings[setting], state.effects.room)),
  );
  return ref.read(effectsProvider.notifier).settingOf(setting);
}

/// The name and the value over a slider, with its two ends below, as on the equalizer page. Decay,
/// Pre-delay and Size are sent when the finger lets go; the number follows the finger.
class _SettingSlider extends ConsumerStatefulWidget {
  const _SettingSlider({required this.setting, required this.surface});

  final EffectSetting setting;
  final Color surface;

  @override
  ConsumerState<_SettingSlider> createState() => _SettingSliderState();
}

class _SettingSliderState extends ConsumerState<_SettingSlider> {
  /// Under the finger, for a setting sent when the finger lets go.
  double? _held;

  static const double _topPadding = 10;
  static const double _bottomPadding = 2;
  static const double _valueMinWidth = 64;

  EffectSetting get _setting => widget.setting;

  /// High cut lies on its slider by octaves (2 to 4 kHz is as long as 8 to 16 kHz); the rest in
  /// straight steps.
  bool get _isByOctaves => _setting == EffectSetting.reverbHighCut;

  double _place(double value) => _isByOctaves ? math.log(value) / math.ln2 : value;

  double _valueAt(double place) => _isByOctaves ? math.pow(2, place).toDouble() : place;

  void _change(SettingTuning tuning, double value) {
    final snapped = tuning.snapped(value);
    if (_setting.isAppliedOnRelease) {
      setState(() => _held = snapped);
    } else {
      ref.read(effectsProvider.notifier).setSetting(_setting, snapped);
    }
  }

  void _letGo(SettingTuning tuning, double value) {
    if (!_setting.isAppliedOnRelease) return;
    ref.read(effectsProvider.notifier).setSetting(_setting, tuning.snapped(value));
    setState(() => _held = null);
  }

  @override
  Widget build(BuildContext context) {
    final wording = EffectSettingWording(AppLocalizations.of(context));
    final colors = context.colors;
    final tuning = ref.watch(tuningProvider.select((all) => all.effects.settingOf(_setting)));
    final value = _held ?? _watchValue(ref, _setting);
    final name = wording.nameOf(_setting);
    final hint = wording.hintOf(_setting);
    final (low, high) = wording.endsOf(_setting, tuning);
    return Padding(
      padding: const EdgeInsets.only(top: _topPadding, bottom: _bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.onSurface),
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: _valueMinWidth),
                child: Text(
                  wording.valueOf(_setting, value),
                  textAlign: TextAlign.end,
                  style: SoundText.sliderValue(context).copyWith(color: colors.primary),
                ),
              ),
            ],
          ),
          Text(hint, style: AppEffectsText.settingsNote.copyWith(color: colors.onSurfaceVariant)),
          ValueSlider(
            label: name,
            value: _place(value.clamp(tuning.min, tuning.max)),
            min: _place(tuning.min),
            max: _place(tuning.max),
            divisions: ((tuning.max - tuning.min) / tuning.step).round(),
            normalValue: null,
            marks: [_place(tuning.min), _place(tuning.max)],
            markLabel: (mark) => mark == _place(tuning.min) ? low : high,
            valueText: (place) => wording.valueOf(_setting, tuning.snapped(_valueAt(place))),
            surface: widget.surface,
            onChanged: (place) => _change(tuning, _valueAt(place)),
            onChangeEnd: (place) => _letGo(tuning, _valueAt(place)),
          ),
        ],
      ),
    );
  }
}

/// A name, a line under it, and a row of choices: Delay's Time, the vocals' Band.
class _SettingChoice extends ConsumerWidget {
  const _SettingChoice({required this.setting});

  final EffectSetting setting;

  static const EdgeInsets _padding = EdgeInsets.only(top: 12, bottom: 4);
  static const double _gap = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wording = EffectSettingWording(AppLocalizations.of(context));
    final colors = context.colors;
    final hint = wording.hintOf(setting);
    final name = wording.nameOf(setting);
    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Text(
              name,
              style: AppEffectsText.settingsLabel.copyWith(color: colors.onSurface),
            ),
          ),
          Text(hint, style: AppEffectsText.settingsNote.copyWith(color: colors.onSurfaceVariant)),
          const SizedBox(height: _gap),
          GlassChoice<double>(
            semanticLabel: name,
            options: wording.choicesOf(setting),
            picked: _watchValue(ref, setting),
            onPicked: (value) => ref.read(effectsProvider.notifier).setSetting(setting, value),
          ),
        ],
      ),
    );
  }
}

/// A switch with its name and a line under it, the whole row a tap target: Delay's Ping-pong.
class _SettingToggle extends ConsumerWidget {
  const _SettingToggle({required this.setting});

  final EffectSetting setting;

  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 10);
  static const double _minHeight = 64;
  static const double _gap = 12;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wording = EffectSettingWording(AppLocalizations.of(context));
    final colors = context.colors;
    final isOn = _watchValue(ref, setting) != 0;
    void flip(bool on) => ref.read(effectsProvider.notifier).setSetting(setting, on ? 1 : 0);
    final hint = wording.hintOf(setting);
    return MergeSemantics(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => flip(!isOn),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Padding(
              padding: _padding,
              child: Row(
                spacing: _gap,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          wording.nameOf(setting),
                          style: AppEffectsText.settingsLabel.copyWith(color: colors.onSurface),
                        ),
                        Text(
                          hint,
                          style: AppEffectsText.settingsNote.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  GlassSwitch(value: isOn, onChanged: flip),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The panel's rounded ground with a thin edge, and a small arrow at its top pointing at the
/// tile's control.
class _PanelPainter extends CustomPainter {
  const _PanelPainter({required this.ground, required this.line, required this.arrowAt});

  final Color ground;
  final Color line;

  /// From the left.
  final double arrowAt;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(EffectSettingsPanel.radius);
    const arrow = EffectSettingsPanel._arrowHeight;
    final edgeRoom = EffectSettingsPanel.radius + arrow;
    final x = arrowAt.clamp(edgeRoom, math.max(edgeRoom, size.width - edgeRoom)).toDouble();
    final shape = Path.combine(
      PathOperation.union,
      Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, radius)),
      Path()
        ..moveTo(x - arrow, 0)
        ..lineTo(x, -arrow)
        ..lineTo(x + arrow, 0)
        ..close(),
    );
    canvas
      ..drawPath(shape, Paint()..color = ground)
      ..drawPath(
        shape,
        Paint()
          ..color = line
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
  }

  @override
  bool shouldRepaint(_PanelPainter old) =>
      old.ground != ground || old.line != line || old.arrowAt != arrowAt;
}
