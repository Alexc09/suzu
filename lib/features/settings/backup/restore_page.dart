import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../core/widgets/page_bar.dart';
import 'backup_page.dart';
import 'backup_view_model.dart';
import 'backup_widgets.dart';
import 'restore_actions.dart';
import 'restore_flow.dart';
import 'song_restore_on_page.dart';
import 'song_restore_stage.dart';
import 'song_restore_view_model.dart';

/// Restore from backup (design `renderRestore`): the backups in the folder and "Choose a backup
/// file…", or what to do when there are none to show.
class RestorePage extends ConsumerStatefulWidget {
  const RestorePage({super.key});

  @override
  ConsumerState<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends ConsumerState<RestorePage> {
  /// Design `.stg-empty`.
  static const EdgeInsets _emptyPadding = EdgeInsets.symmetric(horizontal: 24, vertical: 28);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(backupViewModelProvider.notifier).refresh(),
    );
  }

  Future<void> _chooseFolder() async {
    if (!await ref.read(backupViewModelProvider.notifier).chooseFolder() || !mounted) return;
    final folder = ref.read(backupViewModelProvider).settings.folder?.label ?? '';
    showAppSnackBar(context, message: AppLocalizations.of(context).backupFolderShownSnack(folder));
  }

  /// The buttons rest meanwhile: a large backup takes a moment to open.
  bool _isOpening = false;

  void _chooseFile() => runRestoreFlow(context, ref, () async {
    setState(() => _isOpening = true);
    try {
      return await ref.read(restoreActionsProvider).pickFile();
    } finally {
      if (mounted) setState(() => _isOpening = false);
    }
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(backupViewModelProvider);
    final now = ref.watch(clockProvider).now();
    final folder = state.settings.folder;
    final chooseFile = _isOpening ? null : _chooseFile;
    final Widget body;
    if (!state.isLoaded) {
      body = const SizedBox.shrink();
    } else if (folder == null) {
      body = PageStillContent(
        child: _BelowRestoreCard(
          child: EmptyState(
            icon: AppIcons.folderOff,
            title: l10n.backupRestoreNoFolderTitle,
            message: l10n.backupRestoreNoFolderBody,
            padding: _emptyPadding,
            actions: [
              // Design `.stg-empty .pill-btn.outline { margin-top: 0 }`: 8 apart, as one pair.
              Column(
                spacing: AppSpacing.sm,
                children: [
                  PillButton(
                    label: l10n.backupChooseFolder,
                    icon: AppIcons.folderOpen,
                    onPressed: _chooseFolder,
                  ),
                  PillButton(
                    label: l10n.backupChooseFile,
                    icon: AppIcons.fileOpen,
                    style: PillButtonStyle.outline,
                    onPressed: chooseFile,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    } else if (state.isFolderUnavailable) {
      body = PageListView(
        children: [
          const SongRestoreCard(),
          const SizedBox(height: AppSpacing.xs),
          _FolderClosedCard(
            folderLabel: folder.label,
            onChooseFile: chooseFile,
            onChangeFolder: _chooseFolder,
          ),
        ],
      );
    } else if (state.allBackups.isEmpty) {
      body = PageStillContent(
        child: _BelowRestoreCard(
          child: EmptyState(
            icon: AppIcons.folderOpen,
            title: l10n.backupRestoreNoneTitle(folder.label),
            message: l10n.backupRestoreNoneBody,
            padding: _emptyPadding,
            actions: [
              PillButton(
                label: l10n.backupChooseFile,
                icon: AppIcons.fileOpen,
                onPressed: chooseFile,
              ),
            ],
          ),
        ),
      );
    } else {
      body = PageListView(
        children: [
          const SongRestoreCard(),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.xs,
              AppSpacing.textSide,
              AppSpacing.lg,
            ),
            child: Text(
              l10n.backupRestoreIntro,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          SettingsGroup(
            label: l10n.backupRestoreInFolder(folder.label),
            bottom: ActionRows.gapToCard,
            children: [for (final file in state.allBackups) BackupFileRow(file: file, now: now)],
          ),
          // An action, so a dashed row under the card, not a row of it (design 2026-12-21).
          ActionRows(
            children: [
              ActionRowButton(
                icon: AppIcons.fileOpen,
                title: l10n.backupChooseFile,
                subtitle: l10n.backupChooseFileSubtitle,
                onTap: chooseFile,
              ),
            ],
          ),
        ],
      );
    }
    return SongRestoreEnds(
      child: PageScaffold(title: l10n.backupRestoreRowTitle, body: body),
    );
  }
}

/// An empty page as always; while a restore runs, its card is above and the page scrolls.
class _BelowRestoreCard extends ConsumerWidget {
  const _BelowRestoreCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isRestoring = ref.watch(
      songRestoreViewModelProvider.select((stage) => stage?.isBusy ?? false),
    );
    return isRestoring
        ? SingleChildScrollView(child: Column(children: [const SongRestoreCard(), child]))
        : child;
  }
}

/// The backup folder is gone, or the app may no longer open it.
class _FolderClosedCard extends StatelessWidget {
  const _FolderClosedCard({
    required this.folderLabel,
    required this.onChooseFile,
    required this.onChangeFolder,
  });

  final String folderLabel;
  final VoidCallback? onChooseFile;
  final VoidCallback onChangeFolder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BackupCard(
      icon: AppIcons.folderOff,
      title: l10n.backupRestoreListFailed(folderLabel),
      body: l10n.backupRestoreListFailedBody,
      background: context.colors.errorContainer,
      foreground: context.colors.onErrorContainer,
      style: BackupCardStyle.alert,
      actions: [
        PillButton(
          label: l10n.backupChooseFile,
          icon: AppIcons.fileOpen,
          style: PillButtonStyle.filledError,
          isSmall: true,
          height: AppSizes.pillButtonErrorCardHeight,
          onPressed: onChooseFile,
        ),
        PillButton(
          label: l10n.backupChangeFolder,
          style: PillButtonStyle.outline,
          isSmall: true,
          height: AppSizes.pillButtonErrorCardHeight,
          onPressed: onChangeFolder,
        ),
      ],
    );
  }
}
