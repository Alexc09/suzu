import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/undo_snackbar.dart';
import 'export_sources.dart';
import 'export_view_model.dart';
import 'm3u8_builder.dart';

/// Opens "Export playlist" or "Export all playlists" (spec §4.29). [context] is the page's
/// context: the snackbars after saving show there.
Future<void> showExportSheet(BuildContext context, ExportSelection selection) {
  final request = ExportRequest(
    selection: selection,
    fallbackFileName: AppLocalizations.of(context).exportFallbackFileName,
  );
  return showAppBottomSheet<void>(
    context: context,
    builder: (sheetContext) =>
        ExportSheet(request: request, pageContext: context),
  );
}

class ExportSheet extends ConsumerWidget {
  const ExportSheet({
    super.key,
    required this.request,
    required this.pageContext,
  });

  final ExportRequest request;

  /// Where the snackbars go once the sheet has closed.
  final BuildContext pageContext;

  /// File names listed for "Export all playlists" before "…and N more files".
  static const int _shownFileNames = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = exportViewModelProvider(request);
    final state = ref.watch(provider);

    if (state.isLoading || state.loadError != null || !state.hasSongs) {
      return BottomSheetFrame(
        title: _title(l10n, state),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: state.isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: l10n.loading,
                  ),
                )
              : Text(
                  state.loadError != null
                      ? l10n.exportLoadFailed
                      : l10n.exportNothing,
                ),
        ),
      );
    }

    final viewModel = ref.read(provider.notifier);
    return BottomSheetFrame(
      title: _title(l10n, state),
      subtitle: state.isAll
          ? l10n.exportAllSubtitle(state.files.length, state.songCount)
          : l10n.exportPlaylistSubtitle(
              state.lists.first.name,
              state.songCount,
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GroupLabel(l10n.exportWhoOpens),
          RadioGroup<ExportTarget>(
            groupValue: state.target,
            onChanged: (target) =>
                target == null ? null : viewModel.setTarget(target),
            child: Column(
              children: [
                _TargetRow(
                  value: ExportTarget.thisPhone,
                  title: l10n.exportForPhone,
                  subtitle: l10n.exportForPhoneHint,
                ),
                _TargetRow(
                  value: ExportTarget.computer,
                  title: l10n.exportForComputer,
                  subtitle: l10n.exportForComputerHint,
                ),
              ],
            ),
          ),
          _GroupLabel(
            state.isAll ? l10n.exportFileNames : l10n.exportFileLooks,
          ),
          if (state.isAll)
            _FileNames(
              names: [
                for (final f in state.files.take(_shownFileNames)) f.fileName,
              ],
              moreCount: state.files.length - _shownFileNames,
            )
          else
            _Preview(
              fileName: state.files.first.fileName,
              lines: state.previewLines,
              moreSongs: state.songsAfterPreview,
            ),
          _GroupLabel(l10n.exportSaveTo),
          _SaveFolderRow(
            label: state.folder.label,
            onChange: state.isWorking
                ? null
                : () => _changeFolder(context, viewModel),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              0,
            ),
            child: Text(
              l10n.exportUtf8Note,
              style: context.appText.note.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              0,
            ),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                PillButton(
                  label: l10n.exportShare,
                  icon: AppIcons.share,
                  style: PillButtonStyle.tonal,
                  onPressed: state.isWorking
                      ? null
                      : () => _share(context, viewModel),
                ),
                PillButton(
                  label: l10n.exportSave,
                  icon: AppIcons.download,
                  onPressed: state.isWorking
                      ? null
                      : () => _save(context, viewModel, state),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _title(AppLocalizations l10n, ExportState state) =>
      request.selection is ExportAllPlaylists
      ? l10n.exportAllTitle
      : l10n.exportPlaylistTitle;

  Future<void> _changeFolder(
    BuildContext context,
    ExportViewModel viewModel,
  ) async {
    final outcome = await viewModel.changeFolder();
    if (outcome == ExportOutcome.unavailable && pageContext.mounted) {
      showAppSnackBar(
        pageContext,
        message: AppLocalizations.of(pageContext).exportUnavailable,
      );
    }
  }

  Future<void> _share(BuildContext context, ExportViewModel viewModel) async {
    final outcome = await viewModel.share();
    if (!pageContext.mounted) return;
    _reportProblem(outcome);
  }

  Future<void> _save(
    BuildContext context,
    ExportViewModel viewModel,
    ExportState state,
  ) async {
    final shareLater = viewModel.shareAfterClose();
    final outcome = await viewModel.save();
    if (!pageContext.mounted) return;
    if (outcome != ExportOutcome.done) {
      _reportProblem(outcome);
      return;
    }
    final l10n = AppLocalizations.of(pageContext);
    final message = state.isAll
        ? l10n.exportSavedAll(
            state.files.length,
            state.songCount,
            state.folder.label,
          )
        : l10n.exportSaved(
            state.lists.first.name,
            state.songCount,
            state.folder.label,
          );
    if (context.mounted) Navigator.of(context).pop();
    showAppSnackBar(
      pageContext,
      message: message,
      actionLabel: l10n.exportShare,
      onUndo: () async {
        final shareOutcome = await shareLater();
        if (pageContext.mounted) _reportProblem(shareOutcome);
      },
    );
  }

  void _reportProblem(ExportOutcome outcome) {
    final l10n = AppLocalizations.of(pageContext);
    final message = switch (outcome) {
      ExportOutcome.unavailable => l10n.exportUnavailable,
      ExportOutcome.failed => l10n.exportFailed,
      ExportOutcome.done || ExportOutcome.cancelled => null,
    };
    if (message != null) showAppSnackBar(pageContext, message: message);
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.xl,
      AppSpacing.lg,
      AppSpacing.xl,
      AppSpacing.xs,
    ),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.appText.groupLabel.copyWith(
          color: context.colors.primary,
        ),
      ),
    ),
  );
}

class _TargetRow extends StatelessWidget {
  const _TargetRow({
    required this.value,
    required this.title,
    required this.subtitle,
  });

  final ExportTarget value;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => RadioListTile<ExportTarget>(
    value: value,
    controlAffinity: ListTileControlAffinity.trailing,
    contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
    title: Text(title),
    subtitle: Text(subtitle),
  );
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.fileName,
    required this.lines,
    required this.moreSongs,
  });

  final String fileName;
  final List<String> lines;
  final int moreSongs;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    final mono = Theme.of(context).textTheme.bodySmall?.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: AppFonts.cjkFallback,
      color: colors.onSurface,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: AppRadii.cardRadius,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              fileName,
              style: context.appText.rowTitle.copyWith(color: colors.onSurface),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final line in lines) Text(line, style: mono),
            if (moreSongs > 0) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.exportMoreSongs(moreSongs),
                style: context.appText.note.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FileNames extends StatelessWidget {
  const _FileNames({required this.names, required this.moreCount});

  final List<String> names;
  final int moreCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final name in names)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Text(
                name,
                style: context.appText.rowSubtitle.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
          if (moreCount > 0)
            Text(
              AppLocalizations.of(context).exportMoreFiles(moreCount),
              style: context.appText.note.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class _SaveFolderRow extends StatelessWidget {
  const _SaveFolderRow({required this.label, required this.onChange});

  final String label;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.xl,
        end: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Icon(AppIcons.folder, color: colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              style: context.appText.rowTitle.copyWith(color: colors.onSurface),
            ),
          ),
          TextButton(
            onPressed: onChange,
            child: Text(
              l10n.exportChange,
              semanticsLabel: l10n.exportChangeFolder(label),
            ),
          ),
        ],
      ),
    );
  }
}
