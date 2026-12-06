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
import '../../platform/providers.dart';
import 'tag_editor_cover.dart';
import 'tag_editor_fields.dart';
import 'tag_editor_flow.dart';
import 'tag_editor_head.dart';
import 'tag_editor_sheets.dart';
import 'tag_editor_style.dart';
import 'tag_editor_view_model.dart';

/// "Edit tags" / "Edit N songs" (design tonal-tageditor.js): the head, the backup note, the
/// fields, the cover, the lyrics and the AI note, with Save in the top bar. Back with unsaved changes asks first.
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
              // The bar has no side padding of its own: the design's 4 (`.opage-bar`) + 8 (`.te-save`).
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.md),
              child: PillButton(
                label: l10n.tagEditorSave,
                isSmall: true,
                height: tagEditorButtonHeight,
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
                  TagGroupHeading(l10n.tagEditorTagsHeader),
                  TagEditorFields(request: request),
                  if (ref.read(tagEditorServiceProvider).canEditCovers)
                    TagCoverSection(request: request),
                  TagGroupHeading(l10n.tagEditorLyricsHeader),
                  TagLyricsField(request: request),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.sm,
                      AppSpacing.xl,
                      AppSpacing.md,
                    ),
                    child: Row(
                      children: [
                        Icon(AppIcons.autoAwesome, size: 18, color: colors.onSurfaceVariant),
                        const SizedBox(width: 10),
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
