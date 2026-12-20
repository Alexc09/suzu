import 'dart:math' as math;

import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/focus_only_overlay.dart';
import '../../../core/widgets/pressable.dart';
import '../../../core/widgets/sheet_message.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../shared/effects/effects_wording.dart';

typedef SoundChoice = ({String id, String name, IconData icon});

/// Sounds to pick from: a row that scrolls sideways, whose edge fades where more chips are behind
/// it; in landscape more lines, without the fade. A tap on the picked one switches it off. One that
/// replaces changes nobody saved says so, with Undo.
class SoundChips extends ConsumerWidget {
  const SoundChips({super.key, required this.label, required this.sounds, required this.isWrapped});

  /// The row's name for the screen reader.
  final String label;
  final List<SoundChoice> sounds;
  final bool isWrapped;

  static const double _gap = 8;

  void _pick(BuildContext context, WidgetRef ref, String id) {
    final l10n = AppLocalizations.of(context);
    final effects = ref.read(effectsProvider.notifier);
    final changedName = EffectsWording(l10n).sourceName(ref.read(effectsSummaryProvider));
    final unsaved = effects.pickSound(id);
    if (unsaved == null) return;
    showSnackBarOverSheet(
      context,
      message: changedName == null
          ? l10n.effectsOwnCleared
          : l10n.effectsChangesCleared(changedName),
      // The sheet can be closed by then.
      onUndo: () => effects.putBack(unsaved),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (pickedId, startedFromId) = ref.watch(
      effectsSummaryProvider.select((summary) => (summary.pickedId, summary.startedFromId)),
    );
    final chips = [
      for (final (:id, :name, :icon) in sounds)
        _SoundChip(
          key: ValueKey(id),
          name: name,
          icon: icon,
          isPicked: id == pickedId,
          isChanged: id == startedFromId,
          onTap: () => _pick(context, ref, id),
        ),
    ];
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.listSide);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      child: isWrapped
          ? Padding(
              padding: side,
              child: Wrap(spacing: _gap, children: chips),
            )
          : ChipRowFade(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: side,
                child: Row(spacing: _gap, children: chips),
              ),
            ),
    );
  }
}

/// Fades the edge of the row that has more chips behind it, on either side, only while there is.
class ChipRowFade extends StatefulWidget {
  const ChipRowFade({super.key, required this.child});

  final Widget child;

  /// Design §1j "Nine on one row".
  static const double fade = 28;

  @override
  State<ChipRowFade> createState() => ChipRowFadeState();
}

class ChipRowFadeState extends State<ChipRowFade> {
  bool _isMoreAtStart = false;
  bool _isMoreAtEnd = false;

  /// Chips are behind the start or the end edge, which then fades.
  bool get isMoreAtStart => _isMoreAtStart;
  bool get isMoreAtEnd => _isMoreAtEnd;

  bool _onMetrics(ScrollMetrics metrics) {
    if (metrics.axis != Axis.horizontal) return false;
    final isMoreAtStart = metrics.extentBefore > precisionErrorTolerance;
    final isMoreAtEnd = metrics.extentAfter > precisionErrorTolerance;
    if (isMoreAtStart != _isMoreAtStart || isMoreAtEnd != _isMoreAtEnd) {
      setState(() {
        _isMoreAtStart = isMoreAtStart;
        _isMoreAtEnd = isMoreAtEnd;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final direction = Directionality.of(context);
    // A mask, not a colour on screen: only how much of the row shows.
    const shown = Colors.black;
    const hidden = Colors.transparent;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (notification) => _onMetrics(notification.metrics),
      child: NotificationListener<ScrollUpdateNotification>(
        onNotification: (notification) => _onMetrics(notification.metrics),
        child: ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: (bounds) {
            final share = bounds.width <= 0 ? 0.0 : math.min(ChipRowFade.fade / bounds.width, 0.5);
            return LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [
                _isMoreAtStart ? hidden : shown,
                shown,
                shown,
                _isMoreAtEnd ? hidden : shown,
              ],
              stops: [0, share, 1 - share, 1],
            ).createShader(bounds, textDirection: direction);
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _SoundChip extends StatefulWidget {
  const _SoundChip({
    super.key,
    required this.name,
    required this.icon,
    required this.isPicked,
    required this.isChanged,
    required this.onTap,
  });

  final String name;
  final IconData icon;
  final bool isPicked;

  /// What is set came from this sound and was changed since.
  final bool isChanged;
  final VoidCallback onTap;

  @override
  State<_SoundChip> createState() => _SoundChipState();
}

class _SoundChipState extends State<_SoundChip> {
  /// The icon is 1.3 times the text: 18 at the normal size, and it grows with large text.
  static const double _iconToText = 1.3;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.only(start: 10, end: 14);

  @override
  void didUpdateWidget(_SoundChip old) {
    super.didUpdateWidget(old);
    if (widget.isPicked && !old.isPicked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showWhole());
    }
  }

  /// Large text or another font widens the chips: the picked one is measured again (also when the
  /// sheet opens with one picked), and jumps into sight.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.isPicked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showWhole(isAnimated: false));
    }
  }

  /// The picked one is never half out of sight.
  void _showWhole({bool isAnimated = true}) {
    final row = mounted ? Scrollable.maybeOf(context, axis: Axis.horizontal) : null;
    final chip = mounted ? context.findRenderObject() : null;
    if (row == null || chip == null) return;
    for (final edge in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      row.position.ensureVisible(
        chip,
        duration: !isAnimated || AppMotion.isReduced(context)
            ? Duration.zero
            : AppMotion.effectChange,
        alignmentPolicy: edge,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final ink = widget.isPicked ? colors.onSecondaryContainer : colors.onSurface;
    final textStyle = context.appText.filterChip.copyWith(color: ink);
    final iconSize = MediaQuery.textScalerOf(context).scale(textStyle.fontSize!) * _iconToText;
    return Semantics(
      button: true,
      selected: widget.isPicked,
      label: widget.isChanged
          ? AppLocalizations.of(context).effectsChangedSound(widget.name)
          : widget.name,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: Pressable(
        onTap: widget.onTap,
        borderRadius: AppRadii.chipRadius,
        overlay: focusOnlyOverlay(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          // Room for the dot, also around a chip that large text makes as high as the target.
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: _ChangedDot.outside),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
                    padding: _padding,
                    decoration: BoxDecoration(
                      color: widget.isPicked ? colors.secondaryContainer : null,
                      borderRadius: AppRadii.chipRadius,
                      border: Border.all(
                        color: widget.isPicked
                            ? colors.secondaryContainer
                            : widget.isChanged
                            ? colors.primary
                            : colors.outline,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The check takes the icon's place at the same size, so a pick moves nothing.
                        Icon(
                          widget.isPicked ? AppIcons.check : widget.icon,
                          size: iconSize,
                          color: ink,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        // Large text can be wider than the column in landscape: the words then wrap.
                        Flexible(child: Text(widget.name, style: textStyle)),
                      ],
                    ),
                  ),
                  if (widget.isChanged) const _ChangedDot(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// On the chip's corner, as on a tile whose settings were changed.
class _ChangedDot extends StatelessWidget {
  const _ChangedDot();

  static const double _size = 10;
  static const double _ring = 2;

  /// How far it reaches out of the chip, with its ring.
  static const double outside = 4 + _ring;

  @override
  Widget build(BuildContext context) => PositionedDirectional(
    top: -outside,
    end: -outside,
    child: Container(
      width: _size + 2 * _ring,
      height: _size + 2 * _ring,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.primary,
        border: Border.all(width: _ring, color: context.colors.surface),
      ),
    ),
  );
}
