import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/option_rows.dart';
import '../../core/widgets/whole_words.dart';
import '../../core/widgets/words_and_button.dart';
import '../../shared/song_lists/progression_words.dart';
import 'export_sources.dart';

// What the Export sheets share.

/// In place of the choices when there is nothing to export: why it could not load ([loadError]), or that
/// there are no songs.
String exportEmptyText(AppLocalizations l10n, Object? loadError) => switch (loadError) {
  null => l10n.exportNothing,
  ExportLacksProgressions(:final songCount) => joinSentences(l10n, [
    l10n.exportLoadFailed,
    ?progressionsWaitMessage(l10n, songCount, hasFailed: true),
  ]),
  _ => l10n.exportLoadFailed,
};

/// Design `.xp-fine` and `.xp-files`: 12/17 muted.
TextStyle exportFineStyle(BuildContext context) => Theme.of(context).textTheme.bodySmall!.copyWith(
  height: _fineLineHeight / _fineFontSize,
  color: context.colors.onSurfaceVariant,
);
const double _fineFontSize = 12;
const double _fineLineHeight = 17;

/// Design `.why.xp-snap`: camera icon 18, 10 apart, 13/18 muted, margin 0 24 12.
class ExportSnapshotNote extends StatelessWidget {
  const ExportSnapshotNote(this.text, {super.key});
  final String text;

  static const double _iconSize = 18;
  static const double _gap = 10;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
      child: Row(
        children: [
          Icon(AppIcons.photoCamera, size: _iconSize, color: muted),
          const SizedBox(width: _gap),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: muted)),
          ),
        ],
      ),
    );
  }
}

/// Design `.xp-label`: padding 4 24 8, 600 13/18, muted.
class ExportGroupLabel extends StatelessWidget {
  const ExportGroupLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.xs, AppSpacing.xl, AppSpacing.sm),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.appText.note.copyWith(
          fontWeight: FontWeight.w600,
          color: context.colors.onSurfaceVariant,
        ),
      ),
    ),
  );
}

/// Design `.xp-preview`: margin 0 16 12, padding 12 14 10, page background, 1 dp outline at
/// 60%; the file name with a primary `description` icon, then the code (tag lines muted, path
/// lines primary 500), each line cut to one.
class ExportPreview extends StatelessWidget {
  const ExportPreview({super.key, required this.lines, this.fileName, this.more});

  /// Over the lines, with a file icon.
  final String? fileName;

  /// `isMuted`: a tag line of a playlist file; the others are paths.
  final List<({String text, bool isMuted})> lines;

  /// Under the lines: "…and 43 more songs".
  final String? more;

  static const double _paddingSide = 14;
  static const double _paddingBottom = 10;
  static const double _borderOpacity = 0.6;
  static const double _fileIconSize = 18;
  static const double _fileIconGap = 6;
  static const double _codeFontSize = 11.5;
  static const double _codeLineHeight = 18;
  static const double _moreGap = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final fileName = this.fileName;
    final more = this.more;
    final code = Theme.of(context).textTheme.bodySmall!.copyWith(
      fontFamily: 'monospace',
      fontSize: _codeFontSize,
      height: _codeLineHeight / _codeFontSize,
      fontWeight: FontWeight.w400,
    );
    final tagStyle = code.copyWith(color: colors.onSurfaceVariant);
    final pathStyle = code.copyWith(color: colors.primary, fontWeight: FontWeight.w500);
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.md),
      padding: const EdgeInsets.fromLTRB(_paddingSide, AppSpacing.md, _paddingSide, _paddingBottom),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: colors.outlineVariant.withValues(alpha: _borderOpacity)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (fileName != null) ...[
            Row(
              children: [
                Icon(AppIcons.description, size: _fileIconSize, color: colors.primary),
                const SizedBox(width: _fileIconGap),
                Flexible(
                  child: Text(
                    fileName,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: context.appText.note.copyWith(
                      fontWeight: FontWeight.w600,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          for (final line in lines)
            Text(
              line.text,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: line.isMuted ? tagStyle : pathStyle,
            ),
          if (more != null) ...[
            const SizedBox(height: _moreGap),
            Text(
              more,
              style: Theme.of(
                context,
              ).textTheme.bodySmall!.copyWith(color: colors.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

/// Design `.xp-dest`: folder icon, a small "Save to" over the folder's name, and [button] after
/// them, or below them at large text.
class ExportFolderRow extends StatelessWidget {
  const ExportFolderRow({super.key, required this.label, this.button});

  final String label;
  final ({Widget button, double width})? button;

  /// A long path goes on in the next line after a "/", not in the middle of a folder's name.
  static String pathWords(String path) => path.replaceAll('/', '/\u200b');

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final pathStyle = context.appText.rowTitle.copyWith(color: colors.onSurface);
    final words = Row(
      children: [
        const OptionIconTile(child: Icon(AppIcons.folder)),
        const SizedBox(width: OptionRow.gap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WholeWords(
                child: Text(
                  AppLocalizations.of(context).exportSaveTo,
                  style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 2),
              Text(pathWords(label), semanticsLabel: label, style: pathStyle),
            ],
          ),
        ),
      ],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: OptionRow.defaultMinHeight),
      child: Padding(
        padding: OptionRow.padding,
        child: switch (button) {
          null => words,
          (:final button, :final width) => LayoutBuilder(
            builder: (context, constraints) {
              final isLargeText = MediaQuery.textScalerOf(context).scale(1) > 1;
              final wordsWidth =
                  OptionIconTile.size + OptionRow.gap + textWidthIn(context, label, pathStyle);
              if (isLargeText && wordsWidth + OptionRow.gap + width > constraints.maxWidth) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    words,
                    Align(alignment: AlignmentDirectional.centerEnd, child: button),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: words),
                  const SizedBox(width: OptionRow.gap),
                  button,
                ],
              );
            },
          ),
        },
      ),
    );
  }
}
