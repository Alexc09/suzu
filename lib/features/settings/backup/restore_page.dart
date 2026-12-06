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
import 'backup_page.dart';
import 'backup_view_model.dart';
import 'restore_actions.dart';
import 'restore_flow.dart';

/// Restore from backup (design `renderRestore`): the backups in the folder and "Choose a backup
/// file…", or the empty state.
class RestorePage extends ConsumerStatefulWidget {
  const RestorePage({super.key});

  @override
  ConsumerState<RestorePage> createState() => _RestorePageState();
}

class _RestorePageState extends ConsumerState<RestorePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(backupViewModelProvider.notifier).refresh(),
    );
  }

  void _chooseFile() => runRestoreFlow(context, ref, ref.read(restoreActionsProvider).pickFile);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(backupViewModelProvider);
    final now = ref.watch(clockProvider).now();
    final folder = state.settings.folder;
    final muted = context.appText.note.copyWith(color: context.colors.onSurfaceVariant);
    final Widget body;
    if (!state.isLoaded) {
      body = const SizedBox.shrink();
    } else if (state.backups.isEmpty) {
      body = EmptyState(
        icon: AppIcons.folderOpen,
        title: folder == null
            ? l10n.backupRestoreNoFolderTitle
            : state.isFolderUnavailable
            ? l10n.backupRestoreListFailed(folder.label)
            : l10n.backupRestoreNoneTitle(folder.label),
        message: l10n.backupRestoreNoneBody,
        actions: [
          PillButton(label: l10n.backupChooseFile, icon: AppIcons.fileOpen, onPressed: _chooseFile),
        ],
      );
    } else {
      body = ListView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.xs,
              AppSpacing.textSide,
              0,
            ),
            child: Text(l10n.backupRestoreIntro, style: muted),
          ),
          SettingsGroup(
            label: l10n.backupRestoreInFolder(folder?.label ?? ''),
            children: [for (final file in state.backups) BackupFileRow(file: file, now: now)],
          ),
          SettingsGroup(
            label: '',
            children: [
              SettingsRow(
                icon: AppIcons.fileOpen,
                title: l10n.backupChooseFile,
                subtitle: l10n.backupChooseFileSubtitle,
                trailing: Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant),
                onTap: _chooseFile,
              ),
            ],
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(l10n.backupRestoreRowTitle, style: context.appText.pageBarTitle),
      ),
      body: body,
    );
  }
}
