import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import 'song_info_parts.dart';
import 'song_loudness.dart';

/// Song info's "Loudness" row: the value like the other rows, then its sentences in the label's
/// small text. The whole look of the row is here; its words are in [SongLoudnessWording].
class SongLoudnessRow extends StatelessWidget {
  const SongLoudnessRow({super.key, required this.loudness});

  final SongLoudness loudness;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return MergeSemantics(
      child: Padding(
        padding: songInfoRowPadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              AppIcons.volumeUp,
              size: songInfoRowIconSize,
              color: context.colors.onSurfaceVariant,
            ),
            const SizedBox(width: songInfoRowIconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.songInfoLoudnessLabel, style: songInfoLabelStyle(context)),
                  Text(loudness.value(l10n), style: songInfoValueStyle(context)),
                  for (final note in loudness.notes(l10n))
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: Text(note, style: songInfoLabelStyle(context)),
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
