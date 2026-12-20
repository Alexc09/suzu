import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/sound/effects_controller.dart';
import 'chip_face.dart';
import 'own_sounds_view.dart';

/// "Add your own sound", the last chip of its row: faded, in a dashed line, until the step it opens is
/// open. It is not a sound, so it is never picked.
class AddSoundChip extends ConsumerStatefulWidget {
  const AddSoundChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  ConsumerState<AddSoundChip> createState() => _AddSoundChipState();
}

class _AddSoundChipState extends ConsumerState<AddSoundChip> {
  final _focus = FocusNode();

  static const double _borderWidth = 1.5;
  static const double _borderOpacity = 0.4;
  static const double _hoverOpacity = 0.06;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// A keyboard's focus goes back here when the step closes with nothing set: the bar with Save is
  /// not there then.
  void _onStep(OwnSoundsView? before, OwnSoundsView view) {
    if (!(before?.isAdding ?? false) || view.step != OwnSoundsStep.none) return;
    if (!ref.read(effectsSummaryProvider).isAnySet) _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(ownSoundsViewProvider, _onStep);
    final isOpen = ref.watch(ownSoundsViewProvider.select((view) => view.isAdding));
    final words = AppLocalizations.of(context).effectsAddSound;
    final colors = context.colors;
    return Semantics(
      button: true,
      expanded: isOpen,
      label: words,
      onTap: widget.onTap,
      excludeSemantics: true,
      child: ChipFace(
        icon: AppIcons.add,
        words: words,
        ink: isOpen ? colors.onSurface : colors.onSurfaceVariant,
        iconColor: isOpen ? colors.primary : null,
        hover: colors.onSurface.withValues(alpha: _hoverOpacity),
        focusNode: _focus,
        decoration: ShapeDecoration(
          shape: isOpen
              ? RoundedRectangleBorder(
                  borderRadius: AppRadii.chipRadius,
                  side: BorderSide(color: colors.primary, width: _borderWidth),
                )
              : _DashedBorder(
                  borderRadius: AppRadii.chipRadius,
                  side: BorderSide(
                    color: colors.onSurface.withValues(alpha: _borderOpacity),
                    width: _borderWidth,
                  ),
                ),
        ),
        onTap: widget.onTap,
      ),
    );
  }
}

/// A rounded border in dashes, stretched a little so that they close evenly.
class _DashedBorder extends RoundedRectangleBorder {
  const _DashedBorder({super.side, super.borderRadius});

  static const double _dash = 4;
  static const double _gap = 3;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    final outline = Path()
      ..addRRect(borderRadius.resolve(textDirection).toRRect(rect).deflate(side.width / 2));
    final paint = side.toPaint();
    for (final metric in outline.computeMetrics()) {
      final count = math.max(1, (metric.length / (_dash + _gap)).round());
      final step = metric.length / count;
      final dash = step * _dash / (_dash + _gap);
      for (var i = 0; i < count; i++) {
        canvas.drawPath(metric.extractPath(i * step, i * step + dash), paint);
      }
    }
  }
}
