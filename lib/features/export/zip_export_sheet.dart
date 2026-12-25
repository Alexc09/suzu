import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/option_rows.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/sheet_lock.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../platform/song_zip_service.dart';
import 'export_parts.dart';
import 'export_view_model.dart';
import 'file_size_words.dart';
import 'zip_export_view_model.dart';

/// "Save “Long drive.zip”" (design tonal-plmenu.js `openZip`). The design has no picture of the
/// saving, so it looks like the tag editor's: words and a bar above the buttons.
class ZipExportSheet extends ConsumerWidget {
  const ZipExportSheet({super.key, required this.request, required this.pageContext});

  final ExportRequest request;

  /// Where the snackbars go once the sheet has closed.
  final BuildContext pageContext;

  static const int _shownSongFiles = 3;
  static const double _barRadius = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(zipExportViewModelProvider(request));
    final viewModel = ref.read(zipExportViewModelProvider(request).notifier);
    final contents = state.contents;
    final folder = state.pickedFolder?.label ?? l10n.exportZipDownload;

    if (contents == null) {
      return BottomSheetFrame(
        title: l10n.exportChoiceZip,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: state.loadError == null
              ? Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading))
              : Text(l10n.exportLoadFailed),
        ),
      );
    }

    final size = fileSizeWords(l10n, contents.songBytes);
    final moreSongs = contents.songs.length - _shownSongFiles;
    final problem = state.problem;
    final copied = state.copiedBytes;
    return SheetLock(
      // Only Cancel stops a zip that is being written.
      isLocked: state.isSaving,
      child: BottomSheetFrame(
        title: l10n.exportZipTitle(contents.zipName),
        subtitle: l10n.exportZipSubtitle(contents.fileCount, size),
        footer: SheetActions(
          children: [
            PillButton(
              label: l10n.exportCancel,
              style: PillButtonStyle.tonal,
              onPressed: state.isSaving ? viewModel.cancel : () => Navigator.of(context).pop(),
            ),
            PillButton(
              label: l10n.exportSave,
              icon: AppIcons.download,
              onPressed: state.isSaving || contents.songs.isEmpty
                  ? null
                  : () => _save(context, ref),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExportGroupLabel(l10n.exportZipInside),
            ExportPreview(
              lines: [
                (text: contents.playlistFileName, isMuted: true),
                for (final song in contents.songs.take(_shownSongFiles))
                  (text: song.nameInZip, isMuted: false),
              ],
              more: moreSongs > 0 ? l10n.exportZipMore(moreSongs) : null,
            ),
            if (contents.leftOutCount > 0) _Note(l10n.exportZipLeftOut(contents.leftOutCount)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Text(l10n.exportZipNote, style: exportFineStyle(context)),
            ),
            OptionList(
              bottom: AppSpacing.sm,
              children: [ExportFolderRow(label: folder)],
            ),
            if (problem != null) _Note(_problemWords(l10n, problem, size), isError: true),
            if (copied != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.sm,
                  children: [
                    Text(l10n.exportZipSaving(fileSizeWords(l10n, copied), size)),
                    LinearProgressIndicator(
                      value: contents.songBytes == 0
                          ? null
                          : (copied / contents.songBytes).clamp(0, 1),
                      borderRadius: BorderRadius.circular(_barRadius),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _save(BuildContext context, WidgetRef ref) async {
    final provider = zipExportViewModelProvider(request);
    final name = await ref.read(provider.notifier).save();
    // The sheet was closed, which stopped the export.
    if (!context.mounted) return;
    final state = ref.read(provider);
    final wasStopped = state.problem?.failure == SongZipFailure.cancelled;
    if (name == null && !wasStopped) return;
    closeOwnRouteAndAbove<void>(context);
    if (!pageContext.mounted) return;
    final l10n = AppLocalizations.of(pageContext);
    showAppSnackBar(
      pageContext,
      message: name == null
          ? l10n.exportZipStopped
          : l10n.exportZipSaved(name, state.pickedFolder?.label ?? l10n.exportZipDownload),
    );
  }

  String _problemWords(AppLocalizations l10n, SongZipException problem, String size) =>
      switch (problem.failure) {
        SongZipFailure.cancelled => l10n.exportZipStopped,
        SongZipFailure.folderUnavailable => l10n.exportZipFolderGone,
        SongZipFailure.noSpace => l10n.exportZipNoSpace(size),
        SongZipFailure.tooLarge => l10n.exportZipTooLarge(size),
        SongZipFailure.songUnreadable => l10n.exportZipSongUnreadable(problem.songFileName ?? ''),
        SongZipFailure.writeFailed || SongZipFailure.busy => l10n.exportZipFailed,
      };
}

class _Note extends StatelessWidget {
  const _Note(this.text, {this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.md),
    child: Semantics(
      liveRegion: isError,
      child: Text(
        text,
        style: context.appText.note.copyWith(
          color: isError ? context.colors.error : context.colors.onSurfaceVariant,
        ),
      ),
    ),
  );
}
