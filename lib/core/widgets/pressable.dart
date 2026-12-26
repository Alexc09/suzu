import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/app_motion.dart';

/// The design's "Press" (spec §1.7): shrinks to [pressedScale] in 90 ms while held, springs back
/// on the Bouncy spring, and shows the pressed overlay. Keeps the ink well's focus, keyboard and
/// screen-reader tap. Under "Remove animations" it only shows the overlay.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.pressedScale = AppMotion.pressScale,
    this.pressedWidthScale,
    this.semanticLabel,
    this.isButton = false,
    this.overlayColor,
    this.overlay,
    this.focusNode,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;
  final double pressedScale;

  /// The width while held, when it differs from the height: Now playing's Play gets wider as it gets
  /// flatter. Null uses [pressedScale].
  final double? pressedWidthScale;
  final String? semanticLabel;

  /// The screen reader says that this is a button. Not for one that is told as a button already.
  final bool isButton;

  /// The pressed and pointed-at colour. Null uses the theme's.
  final Color? overlayColor;

  /// In place of [overlayColor], when the states differ.
  final WidgetStateProperty<Color?>? overlay;
  final FocusNode? focusNode;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> with SingleTickerProviderStateMixin {
  late final AnimationController _scale = AnimationController.unbounded(vsync: this, value: 1);

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }

  void _pressDown() {
    if (AppMotion.isReduced(context)) return;
    _scale.animateTo(widget.pressedScale, duration: AppMotion.pressDown, curve: Curves.easeOut);
  }

  void _release() {
    if (AppMotion.isReduced(context)) return;
    _scale.animateWith(SpringSimulation(AppMotion.bouncy.description, _scale.value, 1, 0));
  }

  Widget _scaled(BuildContext context, Widget? child) {
    final widthScale = widget.pressedWidthScale;
    if (widthScale == null) return Transform.scale(scale: _scale.value, child: child);
    final pressedShare = (1 - _scale.value) / (1 - widget.pressedScale);
    return Transform.scale(
      scaleX: 1 + (widthScale - 1) * pressedShare,
      scaleY: _scale.value,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onTap != null || widget.onLongPress != null;
    return Semantics(
      label: widget.semanticLabel,
      button: widget.isButton ? true : null,
      child: AnimatedBuilder(
        animation: _scale,
        builder: _scaled,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            onTapDown: isEnabled ? (_) => _pressDown() : null,
            onTapUp: isEnabled ? (_) => _release() : null,
            onTapCancel: isEnabled ? _release : null,
            borderRadius: widget.borderRadius,
            focusNode: widget.focusNode,
            overlayColor:
                widget.overlay ??
                (widget.overlayColor == null ? null : WidgetStatePropertyAll(widget.overlayColor)),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
