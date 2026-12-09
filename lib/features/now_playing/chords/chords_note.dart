import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// The line under the chords, in every style.
class ChordsNote extends StatelessWidget {
  const ChordsNote({super.key});

  /// From here up the chords view has its layout for large text.
  static const double _largeTextScale = 1.5;

  static bool isLargeText(BuildContext context) {
    const size = 14.0;
    return MediaQuery.textScalerOf(context).scale(size) >= size * _largeTextScale;
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, 2),
    child: Text(
      AppLocalizations.of(context).chordsAiNote,
      textAlign: TextAlign.center,
      style: AppChordsText.note.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}
