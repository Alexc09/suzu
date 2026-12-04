import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/saved_tags/saved_tags_importer.dart';

/// What an import did, in plain words: songs tagged, songs in the file not on this phone (with
/// a few examples), and anything skipped.
class ImportResultSheet extends StatelessWidget {
  const ImportResultSheet({super.key, required this.report});

  final SavedTagsImportReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final lines = [
      l10n.settingsImportMatched(report.matchedSongCount),
      if (report.unmatchedEntryCount > 0)
        l10n.settingsImportUnmatched(report.unmatchedEntryCount),
      if (report.ambiguousEntryCount > 0)
        l10n.settingsImportAmbiguous(report.ambiguousEntryCount),
      if (report.invalidEntryCount > 0)
        l10n.settingsImportInvalid(report.invalidEntryCount),
      if (report.keptPhoneTagsCount > 0)
        l10n.settingsImportKept(report.keptPhoneTagsCount),
    ];
    return BottomSheetFrame(
      title: l10n.settingsImportResultTitle,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(
                  line,
                  style: textTheme.bodyLarge?.copyWith(color: colors.onSurface),
                ),
              ),
            if (report.unmatchedExamples.isNotEmpty) ...[
              Text(
                l10n.settingsImportUnmatchedExamples,
                style: context.appText.note.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              for (final example in report.unmatchedExamples)
                Text(
                  example,
                  style: context.appText.note.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
            ],
            const SizedBox(height: AppSpacing.lg),
            PillButton(
              label: l10n.close,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
