import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// The card under Up next (`tonal-queue.css` `.q-more`): "12 more songs" on the left and
/// "Show 12 more" in primary on the right; the number is the page size, or what is left when
/// that is fewer.
class QueueShowMore extends StatelessWidget {
  const QueueShowMore({
    super.key,
    required this.hiddenCount,
    required this.nextCount,
    required this.onPressed,
  });

  /// Songs not shown yet.
  final int hiddenCount;

  /// Songs a tap adds.
  final int nextCount;
  final VoidCallback onPressed;

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    AppSpacing.sm,
    AppSpacing.listSide,
    0,
  );
  static const double _minHeight = 56;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: _margin,
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
        clipBehavior: Clip.antiAlias,
        child: Semantics(
          button: true,
          child: InkWell(
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _minHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  children: [
                    Icon(AppIcons.expandMore, color: colors.onSurfaceVariant),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        l10n.queueMoreSongs(hiddenCount),
                        // `.q-more`: 600 14.
                        style: textTheme.labelLarge?.copyWith(
                          letterSpacing: 0,
                          color: colors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Text(
                      l10n.queueShowMore(nextCount),
                      // `.q-more small`: 650 13, primary.
                      style: context.appText.rowSubtitle.copyWith(
                        fontWeight: AppFontWeights.semiBoldPlus,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
