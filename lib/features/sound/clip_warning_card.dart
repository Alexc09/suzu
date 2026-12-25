import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import 'sound_format.dart';
import 'sound_styles.dart';

/// "Some songs may distort." with "Lower preamp" (design `snd-clip`).
class ClipWarningCard extends StatelessWidget {
  const ClipWarningCard({super.key, required this.lowerByDb, required this.onLowerPreamp});

  final double lowerByDb;
  final VoidCallback onLowerPreamp;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final amount = SoundFormat(l10n).signed(lowerByDb).replaceFirst('+', '');
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: SoundSizes.largeRadius,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.volumeUp, size: 22, color: colors.error),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.soundClipTitle,
                    style: textTheme.titleSmall?.copyWith(color: colors.onErrorContainer),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.soundClipBody(amount),
                    style: context.appText.body13.copyWith(color: colors.onErrorContainer),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.error,
                      foregroundColor: colors.onError,
                      minimumSize: const Size(0, AppSizes.pillButtonSmallHeight),
                      // A.css `.pill-btn.sm`: 16 at the sides.
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    ),
                    onPressed: onLowerPreamp,
                    child: Text(l10n.soundLowerPreamp),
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
