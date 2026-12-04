import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'dashed_border.dart';

/// Placeholder pill where the app's name and logo will go: "Name TBD" in a dashed outline
/// (spec §2 "Wordmark slot"). [isSmall] is the top bar version (32 high).
class WordmarkSlot extends StatelessWidget {
  const WordmarkSlot({super.key, this.isSmall = false});

  final bool isSmall;

  static const double _height = 44;
  static const double _smallHeight = 32;
  static const double _strokeWidth = 1.5;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = isSmall ? context.appText.wordmarkSmall : context.appText.wordmark;
    return CustomPaint(
      painter: DashedBorderPainter(
        color: colors.outlineVariant,
        radius: AppRadii.full,
        strokeWidth: _strokeWidth,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: isSmall ? _smallHeight : _height),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: isSmall ? 12 : 18, vertical: 4),
          // Width and height factors of 1 keep the pill as small as its text.
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              AppLocalizations.of(context).wordmarkPlaceholder,
              maxLines: 1,
              style: style.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}
