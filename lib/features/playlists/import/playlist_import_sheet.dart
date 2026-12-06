import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/playlist_import/playlist_file_parser.dart';
import '../../../data/playlist_import/playlist_import_result.dart';
import '../sheet_action_row.dart';
import '../sheet_list_card.dart';

/// What the user tapped on the result sheet. Null (the sheet dragged away) counts as Done.
enum PlaylistImportSheetAction { done, openPlaylist, rename }

/// Opens the Import playlist result sheet for [result].
Future<PlaylistImportSheetAction?> showPlaylistImportSheet(
  BuildContext context,
  PlaylistImportResult result,
) => showAppBottomSheet<PlaylistImportSheetAction>(
  context: context,
  builder: (_) => PlaylistImportSheet(result: result),
);

/// The result of importing an .m3u or .m3u8 file: imported (with any songs not on this phone),
/// nothing imported, or a file that couldn't be read.
class PlaylistImportSheet extends StatelessWidget {
  const PlaylistImportSheet({super.key, required this.result});

  final PlaylistImportResult result;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = this.result;
    return switch (result) {
      PlaylistImportUnreadable(:final fileName) => _Layout(
        title: l10n.playlistImportUnreadableTitle(fileName),
        summary: l10n.playlistImportUnreadableSummary,
        isPlaylistMade: false,
      ),
      PlaylistImportNothingFound(:final baseName, :final lineCount, :final missing) => _Layout(
        title: l10n.playlistImportNothingTitle,
        summary: l10n.playlistImportNothingSummary(lineCount, baseName),
        missing: missing,
        isPlaylistMade: false,
      ),
      PlaylistImportDone() => _Layout(
        title: l10n.playlistImportedTitle(result.playlistName),
        summary: result.missing.isEmpty
            ? l10n.playlistImportSummaryAllFound(result.foundCount, result.lineCount)
            : l10n.playlistImportSummaryMissing(
                result.foundCount,
                result.lineCount,
                result.missing.length,
              ),
        nameClash: result.wasRenamed
            ? l10n.playlistImportNameClash(result.baseName, result.playlistName)
            : null,
        missing: result.missing,
        isPlaylistMade: true,
      ),
    };
  }
}

class _Layout extends StatelessWidget {
  const _Layout({
    required this.title,
    required this.summary,
    required this.isPlaylistMade,
    this.nameClash,
    this.missing = const [],
  });

  final String title;

  /// Shown under the title in the sheet's body rather than as the frame's subtitle, which
  /// stops at two lines: at large text sizes the counts would be cut off.
  final String summary;
  final bool isPlaylistMade;
  final String? nameClash;
  final List<PlaylistFileEntry> missing;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final fine = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    void close(PlaylistImportSheetAction action) => Navigator.of(context).pop(action);
    return BottomSheetFrame(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The design's sheet head ends 12 under its summary.
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
            child: Text(summary, style: fine),
          ),
          if (nameClash != null)
            _NameClashNote(
              text: nameClash!,
              onRename: () => close(PlaylistImportSheetAction.rename),
            ),
          if (missing.isNotEmpty) ...[
            _GroupLabel(l10n.playlistImportMissingHeader),
            SheetListCard(
              margin: SheetListCard.groupMargin,
              children: [for (final entry in missing) _MissingRow(entry: entry)],
            ),
            // Design `.xp-fine`: 12/17, 24 from the sides, 16 under the card.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Text(
                isPlaylistMade
                    ? l10n.playlistImportMissingNoteMade
                    : l10n.playlistImportMissingNoteNothing,
                style: _fineStyle(context),
              ),
            ),
          ],
          SheetActionRow(
            children: isPlaylistMade
                ? [
                    PillButton(
                      label: l10n.playlistImportDone,
                      style: PillButtonStyle.tonal,
                      onPressed: () => close(PlaylistImportSheetAction.done),
                    ),
                    PillButton(
                      label: l10n.playlistImportOpen,
                      icon: AppIcons.queueMusic,
                      onPressed: () => close(PlaylistImportSheetAction.openPlaylist),
                    ),
                  ]
                : [
                    PillButton(
                      label: l10n.playlistImportOk,
                      onPressed: () => close(PlaylistImportSheetAction.done),
                    ),
                  ],
          ),
        ],
      ),
    );
  }

  /// `.xp-fine`: 12/17 muted.
  static TextStyle _fineStyle(BuildContext context) => Theme.of(context).textTheme.bodySmall!
      .copyWith(height: _fineLineHeight / _fineFontSize, color: context.colors.onSurfaceVariant);
  static const double _fineFontSize = 12;
  static const double _fineLineHeight = 17;
}

class _NameClashNote extends StatelessWidget {
  const _NameClashNote({required this.text, required this.onRename});

  final String text;
  final VoidCallback onRename;

  static const double _iconSize = 18;
  static const double _iconGap = 10;

  /// `.im-clash .link-btn { min-height: 32px }`.
  static const double _linkHeight = 32;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Design `.why.im-clash`: margin 0 24 12, the Rename link under the text.
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.info, size: _iconSize, color: colors.onSurfaceVariant),
          const SizedBox(width: _iconGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
                TextButton(
                  onPressed: onRename,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, _linkHeight),
                    padding: EdgeInsets.zero,
                    // The touch target stays 48 high; only the drawn link is 32.
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  child: Text(AppLocalizations.of(context).playlistImportRename),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    // Design `.xp-label`: padding 4 24 8, 600 13/18 muted.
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

/// One song not on this phone: the `#EXTINF` name over the path written in the file (design
/// `.im-missing .srow`: min 56, padding 10 16, gap 16, path 12/16).
class _MissingRow extends StatelessWidget {
  const _MissingRow({required this.entry});

  final PlaylistFileEntry entry;

  static const double _minHeight = 56;
  static const double _verticalPadding = 10;

  /// `.srow-main small { margin-top: 2px }`.
  static const double _pathGap = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: _verticalPadding,
          ),
          child: Row(
            children: [
              Icon(AppIcons.musicOff, color: colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.displayName,
                      style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: _pathGap),
                    Text(
                      entry.location,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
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
