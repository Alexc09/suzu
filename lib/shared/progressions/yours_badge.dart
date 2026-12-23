import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// "Yours", beside the name of a chord progression that the user made (design tonal-progs.css
/// `.pg-yours`).
class YoursBadge extends StatelessWidget {
  const YoursBadge({super.key});

  static const double _minHeight = 20;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.only(start: 4, end: 6);
  static const BorderRadius _corners = BorderRadius.all(Radius.circular(6));
  static const double _iconSize = 14;
  static const double _iconGap = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: _minHeight),
      padding: _padding,
      decoration: BoxDecoration(color: colors.secondaryContainer, borderRadius: _corners),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: _iconGap,
        children: [
          Icon(AppIcons.person, size: _iconSize, color: colors.onSecondaryContainer),
          Text(
            AppLocalizations.of(context).progressionYours,
            style: AppChordsText.progressionPlaying.copyWith(color: colors.onSecondaryContainer),
          ),
        ],
      ),
    );
  }
}
