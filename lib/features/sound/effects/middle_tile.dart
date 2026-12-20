import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback, LogicalKeyboardKey;

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import 'tile_gesture.dart';
import 'tile_ground.dart';
import 'tile_room.dart';

/// A range with its normal value in the middle of the tile; each half has its own scale.
@immutable
class MiddleScale {
  const MiddleScale({required this.min, required this.normal, required this.max});

  final double min;
  final double normal;
  final double max;

  static const double middle = 0.5;

  /// The place of [value] on the tile, 0 to 1. Beyond the range it is the edge.
  double shareOf(double value) {
    final inside = value.clamp(min, max);
    return inside < normal
        ? middle * (inside - min) / (normal - min)
        : middle + (max == normal ? 0 : (1 - middle) * (inside - normal) / (max - normal));
  }

  double valueAt(double share) => share < middle
      ? min + (normal - min) * share / middle
      : normal + (max - normal) * (share - middle) / (1 - middle);
}

/// Speed or Pitch in "EQ & FX": a tap puts it into the sound or takes it out, a sideways drag sets it,
/// and it fills from the middle, like Stereo width. For the screen reader it is a slider.
class MiddleTile extends StatefulWidget {
  const MiddleTile({
    super.key,
    required this.icon,
    required this.name,
    required this.scale,
    required this.step,
    required this.bigStep,
    required this.catchShare,
    required this.setValue,
    required this.heardValue,
    required this.words,
    required this.spokenWords,
    required this.onTap,
    required this.onDragStart,
    required this.onDrag,
    required this.onDragEnd,
    required this.onStep,
  });

  final IconData icon;
  final String name;
  final MiddleScale scale;
  final double step;
  final double bigStep;

  /// Under a finger the normal value holds this far from the middle, in shares of the width.
  final double catchShare;

  /// What the sound sets; null: not part of it.
  final double? setValue;

  /// What plays: a step of the keys or the screen reader starts here when nothing is set.
  final double heardValue;

  /// At the top end: "1.25×", "Off", "0.8×, your own".
  final String words;

  /// [words] for the screen reader; for the value after a step too.
  final String Function(double? value) spokenWords;

  final VoidCallback onTap;
  final VoidCallback onDragStart;
  final ValueChanged<double> onDrag;
  final VoidCallback onDragEnd;

  /// From the keys and the screen reader: one change, no drag.
  final ValueChanged<double> onStep;

  @override
  State<MiddleTile> createState() => _MiddleTileState();
}

class _MiddleTileState extends State<MiddleTile> {
  bool _isHeld = false;
  bool _showsFocus = false;

  static const double _focusWidth = 3;
  static const double _focusGap = 2;

  double get _shown => widget.setValue ?? widget.heardValue;

  void _startDrag() {
    widget.onDragStart();
    setState(() => _isHeld = true);
  }

  void _followFinger(Offset position) {
    final left = (position.dx / context.size!.width).clamp(0.0, 1.0);
    final share = Directionality.of(context) == TextDirection.rtl ? 1 - left : left;
    final isCaught = (share - MiddleScale.middle).abs() <= widget.catchShare;
    if (isCaught && widget.setValue != null) HapticFeedback.selectionClick();
    widget.onDrag(isCaught ? widget.scale.normal : widget.scale.valueAt(share));
  }

  void _endDrag() {
    if (!mounted) return;
    widget.onDragEnd();
    setState(() => _isHeld = false);
  }

  double _stepped(double by) => (_shown + by).clamp(widget.scale.min, widget.scale.max);

  void _onKey(_TileMove move) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    widget.onStep(switch (move) {
      _TileMove.more => _stepped(widget.step),
      _TileMove.less => _stepped(-widget.step),
      _TileMove.right => _stepped(isRtl ? -widget.step : widget.step),
      _TileMove.left => _stepped(isRtl ? widget.step : -widget.step),
      _TileMove.muchMore => _stepped(widget.bigStep),
      _TileMove.muchLess => _stepped(-widget.bigStep),
      _TileMove.least => widget.scale.min,
      _TileMove.most => widget.scale.max,
    });
  }

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    includeFocusSemantics: false,
    onShowFocusHighlight: (shows) => setState(() => _showsFocus = shows),
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.arrowUp): _TileMoveIntent(_TileMove.more),
      SingleActivator(LogicalKeyboardKey.arrowDown): _TileMoveIntent(_TileMove.less),
      SingleActivator(LogicalKeyboardKey.arrowRight): _TileMoveIntent(_TileMove.right),
      SingleActivator(LogicalKeyboardKey.arrowLeft): _TileMoveIntent(_TileMove.left),
      SingleActivator(LogicalKeyboardKey.pageUp): _TileMoveIntent(_TileMove.muchMore),
      SingleActivator(LogicalKeyboardKey.pageDown): _TileMoveIntent(_TileMove.muchLess),
      SingleActivator(LogicalKeyboardKey.home): _TileMoveIntent(_TileMove.least),
      SingleActivator(LogicalKeyboardKey.end): _TileMoveIntent(_TileMove.most),
      SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
      SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
    },
    actions: {
      _TileMoveIntent: CallbackAction<_TileMoveIntent>(onInvoke: (intent) => _onKey(intent.move)),
      ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) => widget.onTap()),
    },
    child: Stack(
      clipBehavior: Clip.none,
      fit: StackFit.passthrough,
      children: [
        _tile(),
        if (_showsFocus)
          Positioned.fill(
            left: -_focusGap - _focusWidth,
            top: -_focusGap - _focusWidth,
            right: -_focusGap - _focusWidth,
            bottom: -_focusGap - _focusWidth,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: context.colors.primary, width: _focusWidth),
                  borderRadius: BorderRadius.circular(TileGround.radius + _focusGap + _focusWidth),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _tile() => RawGestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    gestures: {
      TileGestureRecognizer: GestureRecognizerFactoryWithHandlers<TileGestureRecognizer>(
        () => TileGestureRecognizer(debugOwner: this),
        (recognizer) => recognizer
          ..onTap = widget.onTap
          ..onDragStart = _startDrag
          ..onDragUpdate = _followFinger
          ..onDragEnd = _endDrag
          ..canScroll = (() => canSheetScroll(context)),
      ),
    },
    child: _slider(
      child: TileGround(
        filled: TileGround.between(
          widget.scale.shareOf(widget.setValue ?? widget.scale.normal),
          MiddleScale.middle,
        ),
        middle: MiddleScale.middle,
        isHeld: _isHeld,
        builder: (filled) => TwoToneWords(
          filled: filled,
          builder: (color, {required isOnFill}) => SmallTileWords(
            icon: Icon(widget.icon, size: TileRoom.iconSize, color: color),
            amount: Text(
              widget.words,
              textAlign: TextAlign.end,
              style:
                  (widget.setValue == null
                          ? AppEffectsText.tileAmount
                          : AppEffectsText.tileAmountOn)
                      .copyWith(color: color),
            ),
            name: Text(widget.name, style: AppEffectsText.tileName.copyWith(color: color)),
          ),
        ),
      ),
    ),
  );

  Widget _slider({required Widget child}) {
    final l10n = AppLocalizations.of(context);
    final more = _stepped(widget.step);
    final less = _stepped(-widget.step);
    final canMore = _shown < widget.scale.max;
    final canLess = _shown > widget.scale.min;
    return Semantics(
      container: true,
      slider: true,
      label: widget.name,
      value: widget.spokenWords(null),
      increasedValue: canMore ? widget.spokenWords(more) : null,
      decreasedValue: canLess ? widget.spokenWords(less) : null,
      onIncrease: canMore ? () => widget.onStep(more) : null,
      onDecrease: canLess ? () => widget.onStep(less) : null,
      onTap: widget.onTap,
      onTapHint: widget.setValue == null ? l10n.effectsTileOnHint : l10n.effectsTileOffHint,
      excludeSemantics: true,
      child: child,
    );
  }
}

enum _TileMove { more, less, right, left, muchMore, muchLess, least, most }

class _TileMoveIntent extends Intent {
  const _TileMoveIntent(this.move);

  final _TileMove move;
}
