import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import 'search_block_words.dart';
import 'search_blocks.dart';

/// The building-blocks row under Search's field (design tonal-search-query.js / .css).

/// Chip box sizes (design `.sq-block`, `.sq-add`, `.sq-op`, `.chip`): 32 high, with a taller
/// touch area around them.
/// The design gives blocks a 44 touch area (`.sq-block::after`); the app's rule is 48, so rows
/// of blocks sit 16 apart instead of 12, and 8 above the results instead of 6.
const double _blockTouchHeight = AppSizes.minTouchTarget;
const double _quickTouchHeight = AppSizes.minTouchTarget;
const double _kindIconSize = 16;
const double _smallIconSize = 18;
const double _opMinWidth = 36;
const double _kindIconOpacity = 0.8;

/// Under the field (AI on): the quick chips "+ Vocals", "+ Instrumental", "+ Japanese",
/// "+ Korean" and "+ Add" in one sideways row; once a block is on, the blocks with their
/// "and" / "or" buttons, "+ Add" and (2 or more) "Clear all", wrapping.
class SearchBlocksRow extends StatelessWidget {
  const SearchBlocksRow({
    super.key,
    required this.blocks,
    required this.quickKeys,
    required this.onAdd,
    required this.onRemove,
    required this.onFlip,
    required this.onClear,
    required this.onOpenPicker,
  });

  final List<SearchBlock> blocks;

  /// The quick chips still offered (hidden labels left out).
  final List<SearchBlockKey> quickKeys;
  final ValueChanged<SearchBlockKey> onAdd;
  final ValueChanged<SearchBlockKey> onRemove;
  final ValueChanged<int> onFlip;
  final VoidCallback onClear;
  final VoidCallback onOpenPicker;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (blocks.isEmpty) {
      // 12 above the 32 chips and 8 below (design `.sq-quickrow`); the 48 touch areas reach
      // into that space.
      const touchOverhang = (_quickTouchHeight - AppSizes.chipHeight) / 2;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.listSide,
          AppSpacing.md - touchOverhang,
          AppSpacing.listSide,
          AppSpacing.sm - touchOverhang,
        ),
        child: Row(
          children: [
            for (final key in quickKeys) ...[
              _QuickChip(
                label: l10n.searchBlockName(key),
                semanticsLabel: l10n.searchQuickAddLabel(l10n.searchBlockName(key)),
                onTap: () => onAdd(key),
              ),
              const SizedBox(width: AppSpacing.sm),
            ],
            _AddButton(onTap: onOpenPicker, touchHeight: _quickTouchHeight),
          ],
        ),
      );
    }
    // 12 between rows of chips, 6 between chips; 12 above, 6 below (design `.sq-row`).
    const touchOverhang = (_blockTouchHeight - AppSizes.chipHeight) / 2;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.md - touchOverhang,
        AppSpacing.listSide,
        0,
      ),
      child: Wrap(
        spacing: _rowChipGap,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (var i = 0; i < blocks.length; i++) ...[
            if (i > 0) _JoinButton(join: blocks[i].join, onTap: () => onFlip(i)),
            _BlockChip(blockKey: blocks[i].key, onTap: () => onRemove(blocks[i].key)),
          ],
          _AddButton(onTap: onOpenPicker, touchHeight: _blockTouchHeight),
          if (blocks.length >= 2) _ClearBlocksButton(onTap: onClear),
        ],
      ),
    );
  }
}

const double _rowChipGap = 6;

/// A tap area [touchHeight] high around a 32 high chip.
class _ChipTouch extends StatelessWidget {
  const _ChipTouch({
    required this.touchHeight,
    required this.onTap,
    required this.decoration,
    required this.child,
    this.semanticsLabel,
    this.minWidth = 0,
    this.radius = AppRadii.chipRadius,
  });

  final double touchHeight;
  final VoidCallback onTap;
  final Decoration? decoration;
  final Widget child;
  final String? semanticsLabel;
  final double minWidth;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticsLabel,
    excludeSemantics: semanticsLabel != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: touchHeight,
        // widthFactor 1: inside the blocks' Wrap a plain Center would take the whole row width,
        // so every block stood on its own line (design review A04).
        child: Center(
          widthFactor: 1,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              excludeFromSemantics: true,
              borderRadius: radius,
              child: Ink(
                height: AppSizes.chipHeight,
                decoration: decoration,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: minWidth),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// "+ Vocals" (design `.chip.sq-quick`): outlined, 10 left (with the icon) and 14 right.
class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.semanticsLabel, required this.onTap});

  final String label;
  final String semanticsLabel;
  final VoidCallback onTap;

  static const double _startPadding = 10;
  static const double _endPadding = 14;
  static const double _iconGap = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _ChipTouch(
      touchHeight: _quickTouchHeight,
      onTap: onTap,
      semanticsLabel: semanticsLabel,
      decoration: BoxDecoration(
        borderRadius: AppRadii.chipRadius,
        border: Border.all(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: _startPadding, end: _endPadding),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.add, size: _smallIconSize, color: colors.onSurfaceVariant),
            const SizedBox(width: _iconGap),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurface),
            ),
          ],
        ),
      ),
    );
  }
}

/// A block (design `.sq-block`): kind icon, name and ×; a tap takes it out.
class _BlockChip extends StatelessWidget {
  const _BlockChip({required this.blockKey, required this.onTap});

  final SearchBlockKey blockKey;
  final VoidCallback onTap;

  static const double _startPadding = 12;
  static const double _endPadding = 6;
  static const double _gap = 4;

  IconData? get _kindIcon => switch (blockKey.kind) {
    SearchBlockKind.language => AppIcons.translate,
    SearchBlockKind.voice => AppIcons.mic,
    SearchBlockKind.sound => AppIcons.surroundSound,
    SearchBlockKind.instrument => AppIcons.piano,
    SearchBlockKind.style => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final name = l10n.searchBlockName(blockKey);
    final iconColor = colors.onSecondaryContainer.withValues(alpha: _kindIconOpacity);
    final kindIcon = _kindIcon;
    return _ChipTouch(
      touchHeight: _blockTouchHeight,
      onTap: onTap,
      semanticsLabel: l10n.searchRemoveBlock(name, l10n.searchBlockKindWord(blockKey.kind)),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.chipRadius,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.only(start: _startPadding, end: _endPadding),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (kindIcon != null) ...[
              Transform.translate(
                offset: const Offset(-2, 0),
                child: Icon(kindIcon, size: _kindIconSize, color: iconColor),
              ),
              const SizedBox(width: _gap),
            ],
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.appText.filterChip.copyWith(color: colors.onSecondaryContainer),
              ),
            ),
            const SizedBox(width: _gap),
            Icon(AppIcons.close, size: _smallIconSize, color: iconColor),
          ],
        ),
      ),
    );
  }
}

/// The round "and" / "or" between two blocks (design `.sq-op`); a tap flips it.
class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.join, required this.onTap});

  final SearchJoin join;
  final VoidCallback onTap;

  static const double _letterSpacing = 0.36;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return _ChipTouch(
      touchHeight: _blockTouchHeight,
      onTap: onTap,
      minWidth: _opMinWidth,
      radius: AppRadii.pillRadius,
      semanticsLabel: l10n.searchJoinLabel(join.name),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.pillRadius,
        border: Border.all(color: colors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        child: Center(
          widthFactor: 1,
          child: Text(
            l10n.searchJoin(join.name),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
              letterSpacing: _letterSpacing,
            ),
          ),
        ),
      ),
    );
  }
}

/// "+ Add" with a dashed outline (design `.sq-add`): opens the "Add to search" sheet.
class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap, required this.touchHeight});

  final VoidCallback onTap;
  final double touchHeight;

  static const double _startPadding = 8;
  static const double _endPadding = 12;
  static const double _gap = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return _ChipTouch(
      touchHeight: touchHeight,
      onTap: onTap,
      semanticsLabel: l10n.searchAddBlockLabel,
      decoration: null,
      child: CustomPaint(
        painter: DashedBorderPainter(color: colors.outline, radius: AppRadii.chip),
        child: Padding(
          padding: const EdgeInsetsDirectional.only(start: _startPadding, end: _endPadding),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.add, size: _smallIconSize, color: colors.primary),
              const SizedBox(width: _gap),
              Text(
                l10n.searchAddBlock,
                style: context.appText.filterChip.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Clear all" at the end of the blocks (design `.sq-clear`).
class _ClearBlocksButton extends StatelessWidget {
  const _ClearBlocksButton({required this.onTap});

  final VoidCallback onTap;

  static const double _sidePadding = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _ChipTouch(
      touchHeight: _blockTouchHeight,
      onTap: onTap,
      decoration: null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
        child: Center(
          widthFactor: 1,
          child: Text(
            AppLocalizations.of(context).searchClearBlocks,
            style: context.appText.note.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
