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
    builder: (sheetContext) => ExportSheet(request: request, pageContext: context),
  );
}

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
              : Text(state.loadError != null ? l10n.exportLoadFailed : l10n.exportNothing),
        ),
      );
    }

    final viewModel = ref.read(provider.notifier);
    return BottomSheetFrame(
      title: _title(l10n, state),
      subtitle: state.isAll
          ? l10n.exportAllSubtitle(state.files.length, state.songCount)
          : l10n.exportPlaylistSubtitle(state.lists.first.name, state.songCount),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.isSnapshot)
            _SnapshotNote(l10n.exportSnapshotNote(state.songCount))
          else if (state.hasSnapshots)
            _SnapshotNote(l10n.exportSnapshotNoteAll),
          _GroupLabel(l10n.exportWhoOpens),
          _Card(
            children: [
              _TargetRow(
                icon: AppIcons.smartphone,
                title: l10n.exportForPhone,
                subtitle: l10n.exportForPhoneHint,
                isPicked: state.target == ExportTarget.thisPhone,
                onTap: () => viewModel.setTarget(ExportTarget.thisPhone),
              ),
              _TargetRow(
                icon: _computerIcon,
                title: l10n.exportForComputer,
                subtitle: l10n.exportForComputerHint,
                isPicked: state.target == ExportTarget.computer,
                onTap: () => viewModel.setTarget(ExportTarget.computer),
              ),
            ],
          ),
          _GroupLabel(state.isAll ? l10n.exportFirstFile : l10n.exportFileLooks),
          _Preview(
            fileName: state.files.first.fileName,
            lines: state.previewLines,
            moreSongs: state.songsAfterPreview,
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
                style: _fineStyle(context),
              ),
            ),
          _Card(
            bottomMargin: AppSpacing.sm,
            children: [
              _SaveFolderRow(
                label: state.folder.label,
                onChange: state.isWorking ? null : () => _changeFolder(context, viewModel),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Text(l10n.exportUtf8Note, style: _fineStyle(context)),
          ),
          // Design `.sheet-actions.xp-actions`: in the sheet under the note, the two buttons
          // sharing the width.
          _ActionRow(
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
        ],
      ),
    );
  }

  String _title(AppLocalizations l10n, ExportState state) =>
      request.selection is ExportAllPlaylists ? l10n.exportAllTitle : l10n.exportPlaylistTitle;

  Future<void> _changeFolder(BuildContext context, ExportViewModel viewModel) async {
    final outcome = await viewModel.changeFolder();
    if (pageContext.mounted) _reportProblem(outcome);
  }

  Future<void> _share(BuildContext context, ExportViewModel viewModel) async {
    final outcome = await viewModel.share();
    if (!pageContext.mounted) return;
    _reportProblem(outcome);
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
      _reportProblem(outcome);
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
      ExportOutcome.failed => l10n.exportFailed,
      ExportOutcome.done || ExportOutcome.cancelled => null,
    };
    if (message != null) showAppSnackBar(pageContext, message: message);
  }
}

/// Material Symbols `computer` (codepoint checked in the bundled font).
const IconData _computerIcon = IconData(0xe30a, fontFamily: AppIcons.fontFamily);

/// Design `.xp-fine` and `.xp-files`: 12/17 muted.
TextStyle _fineStyle(BuildContext context) => Theme.of(context).textTheme.bodySmall!.copyWith(
  height: _fineLineHeight / _fineFontSize,
  color: context.colors.onSurfaceVariant,
);
const double _fineFontSize = 12;
const double _fineLineHeight = 17;

/// Design `.why.xp-snap`: camera icon 18, 10 apart, 13/18 muted, margin 0 24 12.
class _SnapshotNote extends StatelessWidget {
  const _SnapshotNote(this.text);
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
          Expanded(child: Text(text, style: context.appText.note.copyWith(color: muted))),
        ],
      ),
    );
  }
}

/// Design `.xp-label`: padding 4 24 8, 600 13/18, muted.
class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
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

/// Design `.sgroup`: a `surfaceContainer` card, radius 16, margin 0 16 16, rows split by 55%
/// dividers.
class _Card extends StatelessWidget {
  const _Card({required this.children, this.bottomMargin = AppSpacing.lg});

  final List<Widget> children;
  final double bottomMargin;

  static const double _dividerOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: colors.outlineVariant.withValues(alpha: _dividerOpacity),
    );
    return Container(
      margin: EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, bottomMargin),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: AppRadii.cardRadius),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, child) in children.indexed) ...[if (index > 0) divider, child],
          ],
        ),
      ),
    );
  }
}

/// Design `.srow`: min 64, padding 10 16, 16 between the parts.
class _CardRow extends StatelessWidget {
  const _CardRow({required this.icon, required this.main, this.trailing, this.iconColor});

  final IconData icon;
  final Color? iconColor;
  final Widget main;
  final Widget? trailing;

  static const double _minHeight = 64;
  static const double _verticalPadding = 10;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: _minHeight),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: _verticalPadding),
      child: Row(
        children: [
          Icon(icon, color: iconColor ?? context.colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.lg),
          Expanded(child: main),
          if (trailing != null) ...[const SizedBox(width: AppSpacing.lg), trailing!],
        ],
      ),
    ),
  );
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
    final colors = context.colors;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isPicked,
      child: InkWell(
        onTap: onTap,
        child: _CardRow(
          icon: icon,
          iconColor: isPicked ? colors.primary : null,
          main: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.appText.rowTitle.copyWith(color: colors.onSurface)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
          trailing: _Radio(isPicked: isPicked),
        ),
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

/// Design `.xp-preview`: margin 0 16 12, padding 12 14 10, page background, 1 dp outline at
/// 60%; the file name with a primary `description` icon, then the code (tag lines muted, path
/// lines primary 500), each line cut to one.
class _Preview extends StatelessWidget {
  const _Preview({required this.fileName, required this.lines, required this.moreSongs});

  final String fileName;
  final List<String> lines;
  final int moreSongs;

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
    final l10n = AppLocalizations.of(context);
    final code = Theme.of(context).textTheme.bodySmall!.copyWith(
      fontFamily: 'monospace',
      fontFamilyFallback: AppFonts.cjkFallback,
      fontSize: _codeFontSize,
      height: _codeLineHeight / _codeFontSize,
      fontWeight: FontWeight.w400,
    );
    final tagStyle = code.copyWith(color: colors.onSurfaceVariant);
    final pathStyle = code.copyWith(color: colors.primary, fontWeight: FontWeight.w500);
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.md),
      padding: const EdgeInsets.fromLTRB(
        _paddingSide,
        AppSpacing.md,
        _paddingSide,
        _paddingBottom,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadii.cardRadius,
        border: Border.all(color: colors.outlineVariant.withValues(alpha: _borderOpacity)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
          // "#EXTM3U", then an "#EXTINF" line and a path line per song.
          for (final (index, line) in lines.indexed)
            Text(
              line,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: index == 0 || index.isOdd ? tagStyle : pathStyle,
            ),
          if (moreSongs > 0) ...[
            const SizedBox(height: _moreGap),
            Text(
              l10n.exportMoreSongs(moreSongs),
              style: Theme.of(context).textTheme.bodySmall!.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Design `.xp-dest`: folder icon, a small "Save to" over the folder's name, and an outlined
/// small "Change" pill.
class _SaveFolderRow extends StatelessWidget {
  const _SaveFolderRow({required this.label, required this.onChange});

  final String label;
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    return _CardRow(
      icon: AppIcons.folder,
      main: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.exportSaveTo,
            style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 2),
          Text(label, style: context.appText.rowTitle.copyWith(color: colors.onSurface)),
        ],
      ),
      trailing: Semantics(
        label: l10n.exportChangeFolder(label),
        excludeSemantics: true,
        button: true,
        enabled: onChange != null,
        onTap: onChange,
        child: PillButton(
          label: l10n.exportChange,
          style: PillButtonStyle.outline,
          isSmall: true,
          onPressed: onChange,
        ),
      ),
    );
  }
}

/// The sheet's buttons side by side, sharing the width (design `.sheet-actions.xp-actions`:
/// padding 16 16 4, buttons flex 1, 8 apart). Same as the playlists feature's
/// `SheetActionRow`; features do not import each other.
class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg, AppSpacing.xs),
    child: Row(
      children: [
        for (final (index, child) in children.indexed) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: child),
        ],
      ],
    ),
  );
}
