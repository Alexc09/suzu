import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/playlist_import/playlist_file_parser.dart';
import '../../../data/playlist_import/playlist_import_result.dart';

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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Text(summary, style: fine),
          ),
          if (nameClash != null)
            _NameClashNote(
              text: nameClash!,
              onRename: () => close(PlaylistImportSheetAction.rename),
            ),
          if (missing.isNotEmpty) ...[
            _GroupLabel(l10n.playlistImportMissingHeader),
            for (final entry in missing) _MissingRow(entry: entry),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 0),
              child: Text(
                isPlaylistMade
                    ? l10n.playlistImportMissingNoteMade
                    : l10n.playlistImportMissingNoteNothing,
                style: fine,
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, 0),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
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
          ),
        ],
      ),
    );
  }
}

class _NameClashNote extends StatelessWidget {
  const _NameClashNote({required this.text, required this.onRename});

  final String text;
  final VoidCallback onRename;

  static const double _iconSize = 18;
  static const double _iconGap = 10;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, 0),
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
    padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.lg, AppSpacing.xl, AppSpacing.xs),
    child: Semantics(
      header: true,
      child: Text(text, style: context.appText.groupLabel.copyWith(color: context.colors.primary)),
    ),
  );
}

/// One song not on this phone: the `#EXTINF` name over the path written in the file.
class _MissingRow extends StatelessWidget {
  const _MissingRow({required this.entry});

  final PlaylistFileEntry entry;

  static const double _iconGap = 16;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(AppIcons.musicOff, color: colors.onSurfaceVariant),
            const SizedBox(width: _iconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayName,
                    style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                  ),
                  Text(
                    entry.location,
                    style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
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
