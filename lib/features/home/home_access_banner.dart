import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pill_button.dart';

/// Shown when Android took music access away (spec §4.1 "Music access lost").
class HomeAccessBanner extends StatelessWidget {
  const HomeAccessBanner({super.key, required this.onTurnOn});

  final VoidCallback onTurnOn;

  /// `.dev-banner`: 4 above, 16 at the sides, 12 below; padding 16, 18 at the bottom; the icon
  /// in its own column 14 from the text; title Figtree 650 16/22, 4 to the message, 14 to the
  /// button.
  static const EdgeInsets _margin = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    AppSpacing.xs,
    AppSpacing.listSide,
    AppSpacing.md,
  );
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(16, 16, 16, 18);
  static const double _iconGap = 14;
  static const double _iconTop = 1;
  static const double _buttonGap = 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: _margin,
      child: DecoratedBox(
        decoration: BoxDecoration(color: colors.errorContainer, borderRadius: AppRadii.cardRadius),
        child: Padding(
          padding: _padding,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: _iconTop),
                child: Icon(AppIcons.folderOff, color: colors.onErrorContainer),
              ),
              const SizedBox(width: _iconGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      // Figtree 650 16/22, as the Stats card titles.
                      child: Text(
                        l10n.homeAccessLostTitle,
                        style: context.appText.statsCardTitle.copyWith(
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.homeAccessLostMessage,
                      style: textTheme.bodyMedium?.copyWith(color: colors.onErrorContainer),
                    ),
                    const SizedBox(height: _buttonGap),
                    PillButton(
                      label: l10n.homeAccessTurnOn,
                      style: PillButtonStyle.filledError,
                      onPressed: onTurnOn,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
