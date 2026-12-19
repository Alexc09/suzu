import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/config/tuning.dart';
import '../../../data/providers.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../data/sound/filter_cutoff.dart';
import '../../../platform/models.dart';
import '../../../shared/effects/effects_wording.dart';
import 'effect_settings_control.dart';
import 'open_effect_settings.dart';
import 'tile_gesture.dart';
import 'tile_room.dart';

/// One effect: a tap switches it on or off, a sideways drag sets how much, and the tile fills in
/// `primary`. Stereo width fills from its middle, the original. For the screen reader it is a slider.
/// A control at its top end opens its settings below its row. It rebuilds only for its own amount,
/// its settings and whether they are open.
class EffectTile extends ConsumerStatefulWidget {
  const EffectTile({
    super.key,
    required this.effect,
    this.clearance = EffectSettingsControl.clearance,
    this.hasAmountBelowName = false,
  });

  final SoundEffect effect;

  /// How far the amount keeps from the settings icon.
  final double clearance;

  /// Filter's words don't fit beside its name.
  final bool hasAmountBelowName;

  static const double minHeight = 76;
  static const double radius = 20;
  static const double _emptyOpacity = 0.07;

  @override
  ConsumerState<EffectTile> createState() => _EffectTileState();
}

class _EffectTileState extends ConsumerState<EffectTile> {
  bool _isHeld = false;

  /// What a tap goes back to when this drag ends at 0.
  int _amountBefore = 0;

  final _controlKey = GlobalKey();

  int _filterType = FilterCutoff.lowPass;

  SoundEffect get _effect => widget.effect;
  EffectsController get _controller => ref.read(effectsProvider.notifier);
  EffectsTuning get _tuning => ref.read(tuningProvider).effects;

  void _startDrag() {
    _amountBefore = _controller.lastAmountOf(_effect);
    setState(() => _isHeld = true);
  }

  void _followFinger(Offset position) {
    final range = _tuning.rangeOf(_effect);
    final left = (position.dx / context.size!.width).clamp(0.0, 1.0);
    final share = Directionality.of(context) == TextDirection.rtl ? 1 - left : left;
    final wanted = range.min + share * (range.max - range.min);
    final isWidth = _effect == SoundEffect.stereoWidth;
    final isCaught = isWidth && wanted.abs() <= _tuning.widthCatch;
    final before = ref.read(effectsProvider).amountOf(_effect);
    _controller.setAmount(_effect, isCaught ? 0 : wanted, amountBefore: _amountBefore);
    if (isWidth && before != 0 && ref.read(effectsProvider).amountOf(_effect) == 0) {
      HapticFeedback.selectionClick();
    }
  }

  void _endDrag() {
    if (mounted) setState(() => _isHeld = false);
  }

  bool _isOnControl(Offset globalPosition) {
    final box = _controlKey.currentContext?.findRenderObject();
    return box is RenderBox &&
        box.hasSize &&
        (Offset.zero & box.size).contains(box.globalToLocal(globalPosition));
  }

  bool _canScroll() {
    final position = context.findAncestorStateOfType<ScrollableState>()?.position;
    return position != null && position.maxScrollExtent > position.minScrollExtent;
  }

  @override
  Widget build(BuildContext context) {
    final amount = ref.watch(effectsProvider.select((state) => state.amountOf(_effect)));
    final hasOwnSettings = ref.watch(
      effectsProvider.select((state) => state.hasOwnSettings(_effect)),
    );
    final isOpen = ref.watch(openEffectSettingsProvider.select((open) => open == _effect));
    // The Filter tile shows where it cuts, which its Type changes.
    _filterType = _effect == SoundEffect.filter
        ? ref.watch(effectsProvider.select((state) => filterTypeOf(state.effects, _tuning)))
        : FilterCutoff.lowPass;
    final range = ref.watch(tuningProvider.select((tuning) => tuning.effects.rangeOf(_effect)));
    double shareOf(int amount) => (amount - range.min) / (range.max - range.min);
    final middle = shareOf(0);
    final at = shareOf(amount);
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      gestures: {
        TileGestureRecognizer: GestureRecognizerFactoryWithHandlers<TileGestureRecognizer>(
          () => TileGestureRecognizer(debugOwner: this),
          (recognizer) => recognizer
            ..onTap = (() => _controller.toggle(_effect))
            ..onDragStart = _startDrag
            ..onDragUpdate = _followFinger
            ..onDragEnd = _endDrag
            ..canScroll = _canScroll
            ..isOnControl = _isOnControl,
        ),
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          _ground(amount, at: at, middle: middle, isOpen: isOpen, hasOwnSettings: hasOwnSettings),
          EffectSettingsButton(
            key: _controlKey,
            label: _controlLabel(hasOwnSettings: hasOwnSettings),
            isOpen: isOpen,
            onPressed: () => ref.read(openEffectSettingsProvider.notifier).toggle(_effect),
          ),
        ],
      ),
    );
  }

  String _controlLabel({required bool hasOwnSettings}) {
    final l10n = AppLocalizations.of(context);
    final name = EffectsWording(l10n).nameOf(_effect);
    return hasOwnSettings ? l10n.effectsSettingsChanged(name) : l10n.effectsSettingsOf(name);
  }

  Widget _ground(
    int amount, {
    required double at,
    required double middle,
    required bool isOpen,
    required bool hasOwnSettings,
  }) {
    final colors = context.colors;
    final isWidth = _effect == SoundEffect.stereoWidth;
    return ClipRRect(
      borderRadius: BorderRadius.circular(EffectTile.radius),
      child: TweenAnimationBuilder<Rect?>(
        tween: RectTween(
          end: at < middle ? Rect.fromLTRB(at, 0, middle, 1) : Rect.fromLTRB(middle, 0, at, 1),
        ),
        duration: _isHeld || AppMotion.isReduced(context) ? Duration.zero : AppMotion.effectChange,
        curve: AppMotion.effectChangeCurve,
        builder: (context, filled, _) => CustomPaint(
          painter: _FillPainter(
            filled: _inReadingDirection(filled!),
            fill: colors.primary,
            empty: colors.onSurface.withValues(alpha: EffectTile._emptyOpacity),
            mark: isWidth ? colors.onSurfaceVariant : null,
            markAt: _inReadingDirection(Rect.fromLTRB(middle, 0, middle, 1)).left,
          ),
          child: _content(
            amount,
            _inReadingDirection(filled),
            hasOwnSettings: hasOwnSettings,
            isOpen: isOpen,
          ),
        ),
      ),
    );
  }

  Rect _inReadingDirection(Rect shares) => Directionality.of(context) == TextDirection.rtl
      ? Rect.fromLTRB(1 - shares.right, 0, 1 - shares.left, 1)
      : shares;

  Widget _content(int amount, Rect filled, {required bool hasOwnSettings, required bool isOpen}) {
    final colors = context.colors;
    final wording = EffectsWording(AppLocalizations.of(context));
    _TileFace face(Color color, {required bool isOnFill}) => _TileFace(
      effect: _effect,
      name: wording.nameOf(_effect),
      amount: wording.amount(_effect, amount, filterType: _filterType),
      isOn: amount != 0,
      clearance: widget.clearance,
      hasAmountBelowName: widget.hasAmountBelowName,
      mark: EffectSettingsMark(
        isOpen: isOpen,
        isChanged: hasOwnSettings,
        isOnFill: isOnFill,
        textColor: color,
      ),
      color: color,
    );
    // Drawn twice, so the words stay readable on the filled and on the empty part.
    final words = _slider(
      amount,
      wording,
      hasOwnSettings: hasOwnSettings,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          ClipPath(
            clipper: _FillClipper(filled, isInside: false),
            child: face(colors.onSurface, isOnFill: false),
          ),
          Positioned.fill(
            child: ClipPath(
              clipper: _FillClipper(filled, isInside: true),
              child: face(colors.onPrimary, isOnFill: true),
            ),
          ),
        ],
      ),
    );
    if (_effect != SoundEffect.reverb) return words;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        words,
        _ReverbRooms(isOn: amount != 0),
      ],
    );
  }

  Widget _slider(
    int amount,
    EffectsWording wording, {
    required bool hasOwnSettings,
    required Widget child,
  }) {
    final l10n = AppLocalizations.of(context);
    String valueOf(int amount) {
      final value = wording.amount(_effect, amount, filterType: _filterType);
      return hasOwnSettings ? l10n.effectsOwnSettings(value) : value;
    }

    final more = _tuning.snapped(_effect, amount + _tuning.step);
    final less = _tuning.snapped(_effect, amount - _tuning.step);
    return Semantics(
      container: true,
      slider: true,
      label: wording.nameOf(_effect),
      value: valueOf(amount),
      increasedValue: more == amount ? null : valueOf(more),
      decreasedValue: less == amount ? null : valueOf(less),
      onIncrease: more == amount ? null : () => _controller.setAmount(_effect, more),
      onDecrease: less == amount ? null : () => _controller.setAmount(_effect, less),
      onTap: () => _controller.toggle(_effect),
      onTapHint: amount == 0 ? l10n.effectsTileOnHint : l10n.effectsTileOffHint,
      excludeSemantics: true,
      child: child,
    );
  }
}

/// Small room, Stage, Hall, in the lower part of Reverb's tile.
class _ReverbRooms extends ConsumerWidget {
  const _ReverbRooms({required this.isOn});

  final bool isOn;

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(8, 0, 8, 6);
  static const double _offOpacity = 0.7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: _margin,
      child: Opacity(
        opacity: isOn ? 1 : _offOpacity,
        child: Stack(
          children: [
            // Not see-through: it lies on the filled and on the empty part.
            Positioned.fill(
              top: 2,
              bottom: 2,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(GlassChoiceWell.radius),
                ),
              ),
            ),
            GlassChoice<ReverbRoom>(
              semanticLabel: l10n.effectsRoomLabel,
              options: [
                (ReverbRoom.smallRoom, l10n.effectsSmallRoom),
                (ReverbRoom.stage, l10n.effectsStage),
                (ReverbRoom.hall, l10n.effectsHall),
              ],
              picked: ref.watch(effectsProvider.select((state) => state.effects.room)),
              onPicked: ref.read(effectsProvider.notifier).setRoom,
            ),
          ],
        ),
      ),
    );
  }
}

/// The icon and the amount over the name; on Reverb's wide tile all in one line.
class _TileFace extends StatelessWidget {
  const _TileFace({
    required this.effect,
    required this.name,
    required this.amount,
    required this.isOn,
    required this.clearance,
    required this.hasAmountBelowName,
    required this.mark,
    required this.color,
  });

  final SoundEffect effect;
  final String name;
  final String amount;
  final bool isOn;
  final double clearance;
  final bool hasAmountBelowName;

  /// The settings control's look, at the top end.
  final Widget mark;
  final Color color;

  static const double _iconSize = TileRoom.iconSize;
  static const double _gap = TileRoom.gap;
  static const double _sidePadding = TileRoom.sidePadding;
  static const double _topPadding = 12;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(
    _sidePadding,
    _topPadding,
    EffectSettingsControl.faceEnd,
    12,
  );

  /// Filter's words reach under the control's column, so their row starts this far below its icon;
  /// with the line's own leading they stay clear of it at any text size, and the tile keeps its
  /// height at 100% text.
  static const double _belowControl = 7;
  static const double _filterRowsGap =
      EffectSettingsControl.bottomFromTop - _topPadding - _iconSize + _belowControl;
  static const EdgeInsetsDirectional _widePadding = EdgeInsetsDirectional.fromSTEB(
    14,
    14,
    EffectSettingsControl.faceEnd,
    4,
  );

  static IconData _iconOf(SoundEffect effect) => switch (effect) {
    SoundEffect.reverb => AppIcons.spatialAudio,
    SoundEffect.delay => AppIcons.animation,
    SoundEffect.chorus => AppIcons.groups,
    SoundEffect.flanger => AppIcons.air,
    SoundEffect.lofi => AppIcons.radio,
    SoundEffect.compressor => AppIcons.compress,
    SoundEffect.eightD => AppIcons.threeSixty,
    SoundEffect.filter => AppIcons.filterAlt,
    SoundEffect.phaser => AppIcons.waves,
    SoundEffect.lowerVocals => AppIcons.voiceOverOff,
    SoundEffect.stereoWidth => AppIcons.swapHoriz,
  };

  @override
  Widget build(BuildContext context) {
    final icon = Icon(_iconOf(effect), size: _iconSize, color: color);
    final nameText = Text(name, style: AppEffectsText.tileName.copyWith(color: color));
    final amountText = Text(
      amount,
      textAlign: TextAlign.end,
      style: (isOn ? AppEffectsText.tileAmountOn : AppEffectsText.tileAmount).copyWith(
        color: color,
      ),
    );
    return Stack(
      children: [
        _words(icon, nameText, amountText),
        Positioned.fill(child: mark),
      ],
    );
  }

  Widget _words(Widget icon, Widget nameText, Widget amountText) {
    if (effect == SoundEffect.reverb) {
      // The screen reader's slider is this part alone: it needs a whole touch target.
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
        child: Padding(
          padding: _widePadding,
          child: Row(
            spacing: _gap,
            children: [
              icon,
              Expanded(child: nameText),
              amountText,
            ],
          ),
        ),
      );
    }
    final isFilter = effect == SoundEffect.filter;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: EffectTile.minHeight),
      child: Padding(
        // The control sits at the top end only: the name's row may reach under its column, so
        // "Compressor" stays whole in landscape's three columns.
        padding: _padding.copyWith(end: _padding.start),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: isFilter ? _filterRowsGap : 0,
          children: [
            // Filter's words ("120 Hz–5.3 kHz") are too long beside the control: they sit at
            // the end of the name's row, or below the name in a narrow tile.
            if (isFilter) ...[
              Row(children: [icon]),
              if (hasAmountBelowName)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [nameText, amountText],
                )
              else
                Row(
                  spacing: TileRoom.leastFilterGap,
                  children: [
                    nameText,
                    Expanded(child: amountText),
                  ],
                ),
            ] else ...[
              Padding(
                padding: EdgeInsetsDirectional.only(
                  end: EffectSettingsControl.faceEndWith(clearance) - _sidePadding,
                ),
                child: Row(
                  spacing: _gap,
                  children: [
                    icon,
                    Expanded(child: amountText),
                  ],
                ),
              ),
              nameText,
            ],
          ],
        ),
      ),
    );
  }
}

/// The tile's ground. [filled] holds shares of the width.
class _FillPainter extends CustomPainter {
  const _FillPainter({
    required this.filled,
    required this.fill,
    required this.empty,
    required this.mark,
    required this.markAt,
  });

  final Rect filled;
  final Color fill;
  final Color empty;

  /// Stereo width's original: a short line at the top and the bottom, clear of the words.
  final Color? mark;
  final double markAt;

  static const Size _markSize = Size(2, 8);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = empty)
      ..drawRect(_scaled(filled, size), Paint()..color = fill);
    if (mark case final color?) {
      final left = markAt * size.width - _markSize.width / 2;
      final paint = Paint()..color = color;
      canvas
        ..drawRect(Offset(left, 0) & _markSize, paint)
        ..drawRect(Offset(left, size.height - _markSize.height) & _markSize, paint);
    }
  }

  @override
  bool shouldRepaint(_FillPainter old) =>
      old.filled != filled ||
      old.fill != fill ||
      old.empty != empty ||
      old.mark != mark ||
      old.markAt != markAt;
}

Rect _scaled(Rect shares, Size size) =>
    Rect.fromLTRB(shares.left * size.width, 0, shares.right * size.width, size.height);

/// Only the filled part, or only the rest.
class _FillClipper extends CustomClipper<Path> {
  const _FillClipper(this.filled, {required this.isInside});

  final Rect filled;
  final bool isInside;

  @override
  Path getClip(Size size) {
    final inside = _scaled(filled, size);
    if (isInside) return Path()..addRect(inside);
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(inside);
  }

  @override
  bool shouldReclip(_FillClipper old) => old.filled != filled || old.isInside != isInside;
}
