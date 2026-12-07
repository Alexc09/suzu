import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/option_rows.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/backup/tag_backup_file.dart';
import '../../data/providers.dart';
import 'tag_editor_head.dart';
import 'tag_editor_style.dart';
import 'tag_editor_view_model.dart';
import 'tag_editor_wording.dart';
import 'tag_save_service.dart';

// The tag editor's sheets (design `openConfirm`, `openDiscard`, `resultHTML`), plus the
// backup-folder sheet.

/// No limit on the lines of a sheet's subtitle.
const int _allLines = 99;

/// The backup note in a sheet (`.te-safe.in-sheet`): margin 12 16 8.
const EdgeInsets _sheetNoteMargin = EdgeInsets.fromLTRB(
  AppSpacing.listSide,
  AppSpacing.md,
  AppSpacing.listSide,
  AppSpacing.sm,
);

/// One row of the confirm sheet's change card (`.irow`): icon, label, value.
class _ChangeRow extends StatelessWidget {
  const _ChangeRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, size: 22, color: colors.onSurfaceVariant),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TagEditorText.infoLabel.copyWith(color: colors.onSurfaceVariant),
                ),
                Text(value, style: TagEditorText.infoValue.copyWith(color: colors.onSurface)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// "Save changes to N files?": the change lines, the backup note, Cancel and Save. Save calls
/// [onSave] and shows its progress, then closes. The caller keeps [onSave]'s future, so the
/// outcome arrives even if the sheet was dragged away while saving.
class TagConfirmSheet extends ConsumerWidget {
  const TagConfirmSheet({super.key, required this.request, required this.onSave});

  final TagEditorRequest request;
  final Future<TagSaveOutcome> Function() onSave;

  Future<void> _save(BuildContext context) async {
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    await onSave();
    if (route?.isCurrent ?? false) navigator.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = ref.watch(tagEditorViewModelProvider(request));
    final logic = state.logic;
    final plan = logic.plan();
    final fileCount = plan.changes.length;
    final what = fileCount == 1
        ? plan.changes.single.song.fileName
        : request.listName ?? l10n.tagEditorPickedSongCount(state.songs.length);
    final zipName = tagBackupFileName(ref.read(clockProvider)());
    final progress = state.savingProgress;
    return PopScope(
      canPop: !state.isSaving,
      child: BottomSheetFrame(
        title: l10n.tagEditorConfirmTitle(fileCount),
        subtitle: plan.alreadyMatchCount > 0
            ? l10n.tagEditorAlreadyMatch(what, plan.alreadyMatchCount)
            : what,
        footer: progress != null
            ? null
            : SheetActions(
                gap: AppSpacing.md,
                children: [
                  PillButton(
                    label: l10n.tagEditorCancel,
                    style: PillButtonStyle.tonal,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  PillButton(
                    label: fileCount == 1 ? l10n.tagEditorSave : l10n.tagEditorSaveFiles(fileCount),
                    icon: AppIcons.save,
                    onPressed: () => _save(context),
                  ),
                ],
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // `.info`: a card in the page colour, margin 4 16 0, hairlines between rows.
            TagRowsCard(
              color: colors.surface,
              margin: const EdgeInsets.fromLTRB(
                AppSpacing.listSide,
                AppSpacing.xs,
                AppSpacing.listSide,
                0,
              ),
              children: [
                for (final line in plan.lines)
                  _ChangeRow(
                    icon: changeLineIcon(line),
                    label: changeLineLabel(l10n, line, isManySongs: logic.isManySongs),
                    value: changeLineValue(l10n, line),
                  ),
              ],
            ),
            TagBackupNote(
              title: l10n.tagEditorBackedUpFirst,
              body: l10n.tagEditorBackedUpTo('${state.backupFolderLabel ?? ''}/$zipName'),
              margin: _sheetNoteMargin,
            ),
            if (progress != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.xl,
                  AppSpacing.xs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        progress.$2 <= 1
                            ? l10n.tagEditorSaving
                            : l10n.tagEditorSavingProgress(progress.$1, progress.$2),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    LinearProgressIndicator(
                      value: progress.$2 == 0 ? null : progress.$1 / progress.$2,
                      borderRadius: BorderRadius.circular(4),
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

/// "Discard your changes?" on Back. Closes with true when the user discards.
class TagDiscardSheet extends StatelessWidget {
  const TagDiscardSheet({super.key, required this.changedSongCount});

  final int changedSongCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.tagEditorDiscardTitle,
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.tagEditorKeepEditing,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PillButton(
            label: l10n.tagEditorDiscard,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Text(
              l10n.tagEditorDiscardBody(changedSongCount),
              style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// No backup folder, or it can't be written: nothing changed; choose a folder. Closes with true
/// when the user taps Choose folder.
class TagBackupFolderSheet extends StatelessWidget {
  const TagBackupFolderSheet({super.key, required this.isFolderUnavailable});

  final bool isFolderUnavailable;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: isFolderUnavailable ? l10n.tagEditorFolderFailedTitle : l10n.tagEditorNoFolderTitle,
      subtitle: isFolderUnavailable ? l10n.tagEditorFolderFailedBody : l10n.tagEditorNoFolderBody,
      subtitleMaxLines: _allLines,
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.tagEditorCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PillButton(
            label: l10n.tagEditorChooseFolder,
            icon: AppIcons.folderOpen,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
      child: const SizedBox.shrink(),
    );
  }
}

/// Some files couldn't be changed: "Saved 3 of 5 songs", the failed songs with their reason and
/// path, the backup note, Undo and OK. Closes with true when the user taps Undo.
class TagResultSheet extends StatelessWidget {
  const TagResultSheet({super.key, required this.outcome, required this.backupFolderLabel});

  final TagSaveDone outcome;
  final String? backupFolderLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final savedCount = outcome.saved.length;
    final failedCount = outcome.failed.length;
    return BottomSheetFrame(
      title: savedCount > 0
          ? l10n.tagEditorResultTitle(savedCount, outcome.total)
          : l10n.tagEditorNothingChangedTitle,
      subtitle: savedCount > 0
          ? l10n.tagEditorResultSummary(failedCount)
          : l10n.tagEditorNothingChangedBody(outcome.total),
      subtitleMaxLines: _allLines,
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          if (savedCount > 0)
            PillButton(
              label: l10n.undo,
              icon: AppIcons.undo,
              style: PillButtonStyle.tonal,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          PillButton(label: l10n.tagEditorOk, onPressed: () => Navigator.of(context).pop(false)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TagGroupHeading(l10n.tagEditorCouldntChangeHeader, start: AppSpacing.xl),
          OptionList(
            children: [for (final failed in outcome.failed) _FailedSongRow(failed: failed)],
          ),
          if (savedCount > 0)
            TagBackupNote(
              title: l10n.tagEditorResultBackupTitle(savedCount),
              body: l10n.tagEditorResultBackupBody(
                '${backupFolderLabel ?? ''}/${outcome.backupFileName ?? ''}',
              ),
              margin: _sheetNoteMargin,
            ),
        ],
      ),
    );
  }
}

/// A song whose file couldn't be changed: its title, why, and where the file is.
class _FailedSongRow extends StatelessWidget {
  const _FailedSongRow({required this.failed});

  final FailedTagChange failed;

  /// Design `.te-fail-file { opacity: .8 }`.
  static const double _pathOpacity = 0.8;

  @override
  Widget build(BuildContext context) {
    final song = failed.change.song;
    final muted = context.colors.onSurfaceVariant;
    return OptionRow(
      icon: tagProblemIcon(failed.problem),
      title: song.listTitle,
      subtitleSpan: TextSpan(
        children: [
          TextSpan(
            text: '${tagProblemReason(AppLocalizations.of(context), failed.problem, song)}\n',
          ),
          TextSpan(
            text: song.filePath,
            style: TagEditorText.filePath.copyWith(color: muted.withValues(alpha: _pathOpacity)),
          ),
        ],
      ),
      isTopAligned: true,
    );
  }
}
