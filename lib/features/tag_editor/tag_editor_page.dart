import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/pill_button.dart';
import 'tag_editor_fields.dart';
import 'tag_editor_flow.dart';
import 'tag_editor_head.dart';
import 'tag_editor_sheets.dart';
import 'tag_editor_view_model.dart';

/// "Edit tags" / "Edit N songs" (design tonal-tageditor.js): the head, the backup note, the
/// fields and the AI note, with Save in the top bar. Back with unsaved changes asks first.
class TagEditorPage extends ConsumerWidget {
  const TagEditorPage({super.key, required this.request});

  final TagEditorRequest request;

  Future<void> _onBack(BuildContext context, int changedSongCount) async {
    final isDiscarding = await showAppBottomSheet<bool>(
      context: context,
      builder: (_) => TagDiscardSheet(changedSongCount: changedSongCount),
    );
    if ((isDiscarding ?? false) && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = ref.watch(tagEditorViewModelProvider(request));
    final logic = state.logic;
    final changedSongCount = logic.plan().changes.length;
    final isMany = request.songIds.length > 1;
    return PopScope(
      canPop: changedSongCount == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack(context, changedSongCount);
      },
      child: Scaffold(
        appBar: PageBar(
          title: isMany ? l10n.tagEditorTitleMany(request.songIds.length) : l10n.tagEditorTitleOne,
          actions: [
            Padding(
              // The list's side margin, so the pill does not sit against the screen edge.
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.listSide),
              child: PillButton(
                label: l10n.tagEditorSave,
                isSmall: true,
                onPressed: logic.canSave && !state.isSaving
                    ? () => confirmAndSaveTags(context, request)
                    : null,
              ),
            ),
          ],
        ),
        body: state.isLoading
            ? const ListSkeleton()
            : ListView(
                // Inside the shell the bottom padding is the mini player and the nav bar
                // (review R2-F01), so the last field and the note scroll clear of them.
                padding: EdgeInsets.only(
                  bottom: MediaQuery.paddingOf(context).bottom + AppSizes.scrollEndGap,
                ),
                children: [
                  TagEditorHead(request: request),
                  TagBackupNote(
                    title: l10n.tagEditorBackupNoteTitle,
                    body: state.backupFolderLabel == null
                        ? l10n.tagEditorBackupNoteNoFolder
                        : l10n.tagEditorBackupNoteBody(state.backupFolderLabel!),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.textSide,
                      AppSpacing.md,
                      AppSpacing.textSide,
                      AppSpacing.md,
                    ),
                    child: Semantics(
                      header: true,
                      child: Text(
                        l10n.tagEditorTagsHeader,
                        style: context.appText.groupLabel.copyWith(color: colors.primary),
                      ),
                    ),
                  ),
                  TagEditorFields(request: request),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.sm,
                      AppSpacing.xl,
                      AppSpacing.md,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(AppIcons.autoAwesome, size: 18, color: colors.onSurfaceVariant),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            l10n.tagEditorAiNote,
                            style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                          ),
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
