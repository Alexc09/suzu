import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import 'whole_words.dart';

/// Sizes of the "Soft" buttons above a song list (design tonal-buttons.css): filled, no outline.
abstract final class SoftButtonSizes {
  /// Sort, Filter and Shuffle on one line.
  static const double barHeight = 48;

  /// Shuffle and Play on albums, artists, folders, styles and mixes.
  static const double headHeight = 44;
  static const double radius = 16;
  static const double icon = 20;

  /// Below this screen width Filter is only an icon.
  static const double filterWordMinWidth = 386;
}

/// The line with Sort (takes the free width), Filter and Shuffle above a song list.
class SoftButtonBar extends StatelessWidget {
  const SoftButtonBar({super.key, required this.sort, this.filter, this.shuffle});

  final Widget sort;
  final Widget? filter;
  final Widget? shuffle;

  static const double _gap = 6;

  /// Shuffle's 34 wide ▾ takes touches 14 further out, up to 48, into the side margin.
  static const double _shuffleTouchMargin = 14;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(
      AppSpacing.listSide,
      AppSpacing.sm,
      AppSpacing.listSide - (shuffle == null ? 0 : _shuffleTouchMargin),
      AppSpacing.sm,
    ),
    // Shuffle's touch area already holds the 6 before it.
    child: Row(
      children: [
        Expanded(child: sort),
        if (filter != null) ...[const SizedBox(width: _gap), filter!],
        ?shuffle,
      ],
    ),
  );
}

/// "Release year · Newest first ▾". With too little room the two parts are two lines.
class SoftSortButton extends StatelessWidget {
  const SoftSortButton({
    super.key,
    required this.name,
    required this.order,
    required this.onPressed,
  });

  final String name;

  /// "A to Z". Null for an order with only one direction.
  final String? order;
  final VoidCallback onPressed;

  static const double _lineHeight = 17;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final order = this.order;
    final oneLine = order == null ? name : l10n.librarySortChoice(name, order);
    final nameStyle = Theme.of(context).textTheme.labelLarge!.copyWith(
      height: _lineHeight / 14,
      fontWeight: FontWeight.w600,
      color: context.colors.onSurface,
    );
    final orderStyle = nameStyle.copyWith(
      fontWeight: const FontWeight(450),
      fontVariations: const [FontVariation.weight(450)],
    );
    return _SoftButton(
      semanticLabel: l10n.librarySortButtonLabel(oneLine),
      color: context.colors.surfaceContainerHigh,
      onPressed: onPressed,
      child: Row(
        children: [
          Icon(AppIcons.swapVert, size: SoftButtonSizes.icon, color: context.colors.onSurface),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: order == null
                ? Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: nameStyle)
                : LayoutBuilder(
                    builder: (context, constraints) {
                      final line = TextSpan(
                        style: nameStyle,
                        text: name,
                        children: [
                          TextSpan(text: oneLine.substring(name.length), style: orderStyle),
                        ],
                      );
                      if (_fits(context, line, constraints.maxWidth)) return Text.rich(line);
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          WholeWords(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: nameStyle,
                            ),
                          ),
                          WholeWords(
                            child: Text(
                              order,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: orderStyle,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          Transform.translate(
            offset: const Offset(4, 0),
            child: Icon(
              AppIcons.arrowDropDown,
              size: SoftButtonSizes.icon,
              color: context.colors.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  static bool _fits(BuildContext context, InlineSpan line, double width) {
    final painter = TextPainter(
      text: line,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final fits = painter.width <= width;
    painter.dispose();
    return fits;
  }
}

/// Filter: with filters on it is in the secondary colour and shows their number, not its word.
class SoftFilterButton extends StatelessWidget {
  const SoftFilterButton({super.key, required this.count, required this.onPressed});

  /// How many filters are on.
  final int count;
  final VoidCallback onPressed;

  static const double _badge = 20;
  static const double _badgeSide = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isOn = count > 0;
    final foreground = isOn ? colors.onSecondaryContainer : colors.onSurface;
    final labelStyle = Theme.of(context).textTheme.labelLarge!;
    final showsWord =
        !isOn && MediaQuery.sizeOf(context).width >= SoftButtonSizes.filterWordMinWidth;
    return _SoftButton(
      semanticLabel: isOn ? l10n.libraryFilterOn(count) : l10n.libraryFilter,
      color: isOn ? colors.secondaryContainer : colors.surfaceContainerHigh,
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.sm,
        children: [
          Icon(AppIcons.filterList, size: SoftButtonSizes.icon, color: foreground),
          if (showsWord)
            Text(
              l10n.libraryFilter,
              style: labelStyle.copyWith(color: foreground, fontWeight: FontWeight.w600),
            ),
          if (isOn)
            Container(
              constraints: const BoxConstraints(minWidth: _badge, minHeight: _badge),
              padding: const EdgeInsets.symmetric(horizontal: _badgeSide),
              decoration: BoxDecoration(color: colors.primary, borderRadius: AppRadii.pillRadius),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  '$count',
                  style: labelStyle.copyWith(
                    fontSize: 12,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: colors.onPrimary,
                    fontFeatures: AppFonts.tabularFigures,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SoftButton extends StatelessWidget {
  const _SoftButton({
    required this.semanticLabel,
    required this.color,
    required this.onPressed,
    required this.child,
  });

  final String semanticLabel;
  final Color color;
  final VoidCallback onPressed;
  final Widget child;

  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 12);

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    button: true,
    excludeSemantics: true,
    onTap: onPressed,
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(SoftButtonSizes.radius),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(SoftButtonSizes.radius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SoftButtonSizes.barHeight),
          child: Padding(
            padding: _padding,
            child: Center(widthFactor: 1, heightFactor: 1, child: child),
          ),
        ),
      ),
    ),
  );
}
