import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/providers.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../shared/effects/effects_wording.dart';

/// The ready-made sounds: a row that scrolls sideways, in landscape more lines. A tap on the picked
/// one switches it off.
class ReadyMadeChips extends ConsumerWidget {
  const ReadyMadeChips({super.key, required this.isWrapped});

  final bool isWrapped;

  static const double _gap = 8;

  /// The mood of each sound (design §1j, the user's pick "Own icons").
  static IconData _iconOf(String id) => switch (id) {
    'slowed' => AppIcons.nightlight,
    'singAlong' => AppIcons.micExternalOn,
    'lofi' => AppIcons.album,
    'concertHall' => AppIcons.stadium,
    _ => throw ArgumentError.value(id, 'id', 'a ready-made sound without an icon'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wording = EffectsWording(l10n);
    final pickedId = ref.watch(effectsSummaryProvider.select((summary) => summary.pickedId));
    final chips = [
      for (final sound in ref.watch(tuningProvider).effects.readyMade)
        _ReadyMadeChip(
          key: ValueKey(sound.id),
          name: wording.readyMadeName(sound.id),
          icon: _iconOf(sound.id),
          isPicked: sound.id == pickedId,
          onTap: () => ref.read(effectsProvider.notifier).pickReadyMade(sound.id),
        ),
    ];
    const side = EdgeInsets.symmetric(horizontal: AppSpacing.listSide);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.effectsReadyMade,
      child: isWrapped
          ? Padding(
              padding: side,
              child: Wrap(spacing: _gap, children: chips),
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: side,
              child: Row(spacing: _gap, children: chips),
            ),
    );
  }
}

class _ReadyMadeChip extends StatefulWidget {
  const _ReadyMadeChip({
    super.key,
    required this.name,
    required this.icon,
    required this.isPicked,
    required this.onTap,
  });

  final String name;
  final IconData icon;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  State<_ReadyMadeChip> createState() => _ReadyMadeChipState();
}

class _ReadyMadeChipState extends State<_ReadyMadeChip> {
  /// The icon is 1.3 times the text: 18 at the normal size, and it grows with large text.
  static const double _iconToText = 1.3;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.only(start: 10, end: 14);

  @override
  void didUpdateWidget(_ReadyMadeChip old) {
    super.didUpdateWidget(old);
    if (widget.isPicked && !old.isPicked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _showWhole());
    }
  }

  /// The picked one is never half out of sight.
  void _showWhole() {
    final row = mounted ? Scrollable.maybeOf(context, axis: Axis.horizontal) : null;
    final chip = mounted ? context.findRenderObject() : null;
    if (row == null || chip == null) return;
    for (final edge in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      row.position.ensureVisible(
        chip,
        duration: AppMotion.isReduced(context) ? Duration.zero : AppMotion.effectChange,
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
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: AppRadii.chipRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
              padding: _padding,
              decoration: BoxDecoration(
                color: widget.isPicked ? colors.secondaryContainer : null,
                borderRadius: AppRadii.chipRadius,
                border: Border.all(
                  color: widget.isPicked ? colors.secondaryContainer : colors.outline,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The check takes the icon's place at the same size, so a pick moves nothing.
                  Icon(widget.isPicked ? AppIcons.check : widget.icon, size: iconSize, color: ink),
                  const SizedBox(width: AppSpacing.xs),
                  Text(widget.name, style: textStyle),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
