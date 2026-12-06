import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// "Our promise: no update removes a feature" (design `.stg-card.stg-promise`,
/// tonal-settings.css:12-21): `surfaceContainer`, margin 0 16 16, padding 18 20, gap 14, a 28 dp
/// `primary` icon (dark: `onSecondaryContainer`), title 650 15/20, text 13/18 muted 6 below.
/// On About and What's new.
class PromiseCard extends StatelessWidget {
  const PromiseCard({super.key});

  static const double _iconSize = 28;
  static const double _iconTop = 1;
  static const double _gap = 14;
  static const double _textGap = 6;
  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 20, vertical: 18);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.listSide,
          0,
          AppSpacing.listSide,
          AppSpacing.lg,
        ),
        padding: _padding,
        decoration: BoxDecoration(
          color: colors.surfaceContainer,
          borderRadius: AppRadii.cardRadius,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: _iconTop),
              child: Icon(
                AppIcons.handshake,
                size: _iconSize,
                fill: 1,
                color: isDark ? colors.onSecondaryContainer : colors.primary,
              ),
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.whatsNewPromiseTitle,
                    style: context.appText.rowTitle.copyWith(
                      color: colors.onSurface,
                      fontWeight: AppFontWeights.semiBoldPlus,
                    ),
                  ),
                  const SizedBox(height: _textGap),
                  Text(
                    l10n.whatsNewPromiseBody,
                    style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
