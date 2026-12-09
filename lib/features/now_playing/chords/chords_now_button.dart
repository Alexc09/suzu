import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/widgets/pill_button.dart';

/// "Now": back to the song after looking ahead. [icon] points to where the song is.
class ChordsNowButton extends StatelessWidget {
  const ChordsNowButton({super.key, required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => PillButton(
    label: AppLocalizations.of(context).chordsNow,
    icon: icon,
    isSmall: true,
    onPressed: onPressed,
  );
}
