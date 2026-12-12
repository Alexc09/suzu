import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/brand_colors.dart';

/// The wordmark "Suzu" in the bell colour: the top of Home, Welcome and About. Pass the size's
/// style (`context.appText.wordmarkTopBar`, `wordmarkWelcome` or `wordmarkAbout`). It is the
/// logo, so it keeps its size when the system text is bigger; a screen reader reads "Suzu".
class SuzuWordmark extends StatelessWidget {
  const SuzuWordmark({super.key, required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return Text(
      AppLocalizations.of(context).appTitle,
      maxLines: 1,
      softWrap: false,
      textScaler: TextScaler.noScaling,
      style: style.copyWith(color: BrandColors.wordmarkFor(Theme.of(context).brightness)),
    );
  }
}
