import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:music_player/core/widgets/option_rows.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/sheet_message.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../core/widgets/words_and_button.dart';
import 'export_parts.dart';
import 'export_sources.dart';
import 'export_view_model.dart';
import 'm3u8_builder.dart';

/// Opens [ExportSheet] over the page of [pageContext]. What goes wrong while it is open shows over
/// the sheet, and moves to the page when it closes.
Future<void> openPlaylistFileSheet(BuildContext pageContext, ExportRequest request) async {
  final page = ScaffoldMessenger.of(pageContext);
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: pageContext,
    builder: (_) => SheetMessageScope(
      message: message,
      child: ExportSheet(request: request, pageContext: pageContext),
    ),
  );
  message.moveToPage(page);
}

/// "Playlist file only", and "Export all playlists" (spec §4.29). [pageContext] is the page's
/// context: the snackbars after saving show there.
class ExportSheet extends ConsumerWidget {
  const ExportSheet({super.key, required this.request, required this.pageContext});

  final ExportRequest request;

  /// Where the snackbars go once the sheet has closed.
  final BuildContext pageContext;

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
              ? Center(child: CircularProgressIndicator(semanticsLabel: l10n.loading))
              : Text(exportEmptyText(l10n, state.loadError)),
        ),
      );
    }

    final viewModel = ref.read(provider.notifier);
    return BottomSheetFrame(
      title: _title(l10n, state),
      subtitle: state.isAll
          ? l10n.exportAllSubtitle(state.files.length, state.songCount)
          : l10n.exportPlaylistSubtitle(state.lists.first.name, state.songCount),
      footer: SheetActions(
        children: [
          PillButton(
            label: l10n.exportShare,
            icon: AppIcons.share,
            style: PillButtonStyle.tonal,
            onPressed: state.isWorking ? null : () => _share(context, viewModel),
          ),
          PillButton(
            label: l10n.exportSave,
            icon: AppIcons.download,
            onPressed: state.isWorking ? null : () => _save(context, ref, viewModel, state),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.isSnapshot)
            ExportSnapshotNote(l10n.exportSnapshotNote(state.songCount))
          else if (state.hasSnapshots)
            ExportSnapshotNote(l10n.exportSnapshotNoteAll),
          ExportGroupLabel(l10n.exportWhoOpens),
          OptionList(
            children: [
              _TargetRow(
                icon: AppIcons.smartphone,
                title: l10n.exportForPhone,
                subtitle: l10n.exportForPhoneHint,
                isPicked: state.target == ExportTarget.thisPhone,
                onTap: () => viewModel.setTarget(ExportTarget.thisPhone),
              ),
              _TargetRow(
                icon: AppIcons.computer,
                title: l10n.exportForComputer,
                subtitle: l10n.exportForComputerHint,
                isPicked: state.target == ExportTarget.computer,
                onTap: () => viewModel.setTarget(ExportTarget.computer),
              ),
            ],
          ),
          ExportGroupLabel(state.isAll ? l10n.exportFirstFile : l10n.exportFileLooks),
          ExportPreview(
            fileName: state.files.first.fileName,
            // "#EXTM3U", then an "#EXTINF" line and a path line per song.
            lines: [
              for (final (index, line) in state.previewLines.indexed)
                (text: line, isMuted: index == 0 || index.isOdd),
            ],
            more: state.songsAfterPreview > 0
                ? l10n.exportMoreSongs(state.songsAfterPreview)
                : null,
          ),
          if (state.isAll)
            // Design `.xp-files`: margin -4 24 12 (4 up into the preview's 12 gap).
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                0,
                AppSpacing.xl,
                AppSpacing.md - AppSpacing.xs,
              ),
              child: Text(
                [for (final file in state.files) file.fileName].join(l10n.exportFileNameSeparator),
                style: exportFineStyle(context),
              ),
            ),
          OptionList(
            bottom: AppSpacing.sm,
            children: [
              ExportFolderRow(
                label: state.folder.label,
                button: (
                  button: _ChangeFolderButton(
                    folder: state.folder.label,
                    onPressed: state.isWorking ? null : () => _changeFolder(context, viewModel),
                  ),
                  width: _ChangeFolderButton.widthIn(context),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Text(l10n.exportUtf8Note, style: exportFineStyle(context)),
          ),
        ],
      ),
    );
  }

  String _title(AppLocalizations l10n, ExportState state) =>
      request.selection is ExportAllPlaylists ? l10n.exportAllTitle : l10n.exportPlaylistTitle;

  Future<void> _changeFolder(BuildContext context, ExportViewModel viewModel) async {
    final outcome = await viewModel.changeFolder();
    _reportProblem(context.mounted ? context : null, outcome);
  }

  Future<void> _share(BuildContext context, ExportViewModel viewModel) async {
    final outcome = await viewModel.share();
    _reportProblem(context.mounted ? context : null, outcome);
  }

  Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    ExportViewModel viewModel,
    ExportState state,
  ) async {
    final shareLater = viewModel.shareAfterClose();
    final outcome = await viewModel.save();
    if (!pageContext.mounted) return;
    if (outcome != ExportOutcome.done) {
      _reportProblem(context.mounted ? context : null, outcome);
      return;
    }
    // Save may have asked for the folder first, so the folder comes from the state after it.
    final folder = context.mounted
        ? ref.read(exportViewModelProvider(request)).folder
        : state.folder;
    final l10n = AppLocalizations.of(pageContext);
    final message = state.isAll
        ? l10n.exportSavedAll(state.files.length, state.songCount, folder.label)
        : l10n.exportSaved(state.lists.first.name, state.songCount, folder.label);
    if (context.mounted) closeOwnRoute(context);
    showAppSnackBar(
      pageContext,
      message: message,
      action: (
        label: l10n.exportShare,
        onPressed: () async {
          final shareOutcome = await shareLater();
          _reportProblem(null, shareOutcome);
        },
      ),
    );
  }

  /// Over the sheet that [sheetContext] is in; on the page when it is null, as the sheet has closed.
  void _reportProblem(BuildContext? sheetContext, ExportOutcome outcome) {
    final context = sheetContext ?? pageContext;
    if (!context.mounted) return;
    final message = switch (outcome) {
      ExportOutcome.failed => AppLocalizations.of(context).exportFailed,
      ExportOutcome.done || ExportOutcome.cancelled => null,
    };
    if (message != null) showSnackBarOverSheet(context, message: message);
  }
}

/// One "Who will open the file?" choice: icon (primary when picked), title and hint, and a
/// 20 dp radio (design `.xp-radio`).
class _TargetRow extends StatelessWidget {
  const _TargetRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isPicked,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isPicked,
      child: OptionRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        isPicked: isPicked,
        isChoice: true,
        onTap: onTap,
        trailing: _Radio(isPicked: isPicked),
      ),
    );
  }
}

class _Radio extends StatelessWidget {
  const _Radio({required this.isPicked});
  final bool isPicked;

  static const double _size = 20;
  static const double _border = 2;
  static const double _dot = 10;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isPicked ? colors.primary : colors.onSurfaceVariant,
            width: _border,
          ),
        ),
        child: AnimatedScale(
          scale: isPicked ? 1 : 0,
          duration: kThemeAnimationDuration,
          child: Container(
            width: _dot,
            height: _dot,
            decoration: BoxDecoration(shape: BoxShape.circle, color: colors.primary),
          ),
        ),
      ),
    );
  }
}

class _ChangeFolderButton extends StatelessWidget {
  const _ChangeFolderButton({required this.folder, required this.onPressed});

  final String folder;
  final VoidCallback? onPressed;

  /// Left and right of the word, with the outline.
  static const double _sides = 34;

  static double widthIn(BuildContext context) =>
      textWidthIn(
        context,
        AppLocalizations.of(context).exportChange,
        Theme.of(context).textTheme.labelLarge!,
      ) +
      _sides;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.exportChangeFolder(folder),
      excludeSemantics: true,
      button: true,
      enabled: onPressed != null,
      onTap: onPressed,
      child: PillButton(
        label: l10n.exportChange,
        style: PillButtonStyle.outline,
        isSmall: true,
        onPressed: onPressed,
      ),
    );
  }
}
