import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/backup/backup_file_names.dart';
import '../../../data/providers.dart' show tuningProvider;
import '../../../data/settings/backup_settings_store.dart';
import '../../../platform/backup_folder_service.dart';
import 'backup_view_model.dart';
import '../settings_parts.dart';
import 'backup_widgets.dart';
import 'backup_wording.dart';
import 'restore_actions.dart';
import 'restore_flow.dart';
import 'restore_page.dart';

/// Settings › Backup (design `renderBackup`): the status card, automatic backup, the folder,
/// what a backup holds, Back up now, recent backups and the way to Restore from backup.
class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  @override
  void initState() {
    super.initState();
    // The folder may have changed in a file manager since the page was last open.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(backupViewModelProvider.notifier).refresh(),
    );
  }

  Future<void> _backUpNow() async {
    final l10n = AppLocalizations.of(context);
    final result = await ref.read(backupViewModelProvider.notifier).backUpNow();
    if (!mounted) return;
    switch (result) {
      case BackupSaved(:final fileName, :final folderLabel):
        showAppSnackBar(context, message: l10n.backupSavedSnack(folderLabel, fileName));
      case BackupNotSaved(:final folderLabel):
        showAppSnackBar(context, message: l10n.backupFailedSnack(folderLabel));
      case BackupFolderNotPicked() || BackupAlreadyRunning():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(backupViewModelProvider);
    final viewModel = ref.read(backupViewModelProvider.notifier);
    final settings = state.settings;
    final keepCount = ref.watch(tuningProvider).backup.keepCount;
    final now = ref.watch(clockProvider).now();
    final hasBackups = state.backups.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(l10n.backupPageTitle, style: context.appText.pageBarTitle),
      ),
      body: ListView(
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.xl),
        children: [
          const SizedBox(height: AppSpacing.xs),
          if (state.isLoaded) _StatusCard(state: state, now: now, onBackUpNow: _backUpNow),
          SettingsGroup(
            label: l10n.backupAutoHeader,
            children: [
              SettingsSwitchRow(
                icon: AppIcons.backup,
                title: l10n.backupAutoSwitch,
                subtitle: !settings.isAutomatic
                    ? l10n.backupAutoOffSubtitle
                    : settings.interval == BackupInterval.daily
                    ? l10n.backupAutoDailySubtitle(keepCount)
                    : l10n.backupAutoWeeklySubtitle(keepCount),
                value: settings.isAutomatic,
                onChanged: viewModel.setAutomatic,
              ),
              if (settings.isAutomatic)
                SettingsRow(
                  icon: AppIcons.calendarMonth,
                  title: l10n.backupHowOften,
                  below: SegmentedButton<BackupInterval>(
                    segments: [
                      ButtonSegment(value: BackupInterval.daily, label: Text(l10n.backupEveryDay)),
                      ButtonSegment(
                        value: BackupInterval.weekly,
                        label: Text(l10n.backupEveryWeek),
                      ),
                    ],
                    selected: {settings.interval},
                    style: settingsSegmentedButtonStyle,
                    showSelectedIcon: true,
                    selectedIcon: const Icon(AppIcons.check),
                    onSelectionChanged: (picked) => viewModel.setInterval(picked.single),
                  ),
                ),
              SettingsRow(
                icon: state.hasFailed ? AppIcons.folderOff : AppIcons.folder,
                title: settings.folder?.label ?? l10n.backupFolderNone,
                subtitle: state.hasFailed ? l10n.backupFolderCantSave : l10n.backupFolderSubtitle,
                trailing: PillButton(
                  label: settings.folder == null
                      ? l10n.backupFolderChoose
                      : l10n.backupFolderChange,
                  style: PillButtonStyle.outline,
                  height: settingsSubPageSmallButtonHeight,
                  onPressed: viewModel.chooseFolder,
                ),
              ),
            ],
          ),
          BackupHeader(l10n.backupHoldsHeader),
          if (state.counts case final counts?)
            BackupContentsList(
              // One Playlists row for both kinds, as in the design.
              playlists: counts.playlists + counts.smartPlaylists,
              favourites: counts.favourites,
              ratings: counts.ratings,
              tagFixes: counts.tagFixes,
            ),
          BackupNote(l10n.backupMusicNotCopied),
          if (hasBackups && !state.hasFailed)
            // Design `.stg-btnrow` (tonal-settings.css:48-49): full width, padding 16 16 8.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.listSide,
                AppSpacing.lg,
                AppSpacing.listSide,
                AppSpacing.sm,
              ),
              child: _BackUpNowButton(
                isBusy: state.isBackingUp,
                onPressed: _backUpNow,
                isFullWidth: true,
              ),
            ),
          if (hasBackups)
            SettingsGroup(
              label: l10n.backupRecentHeader,
              children: [for (final file in state.backups) BackupFileRow(file: file, now: now)],
            )
          else ...[
            BackupHeader(l10n.backupRecentHeader),
            // Design `.stg-intro` (tonal-settings.css:3): 14/20, padding 4 20 16.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.textSide,
                AppSpacing.xs,
                AppSpacing.textSide,
                AppSpacing.lg,
              ),
              child: Text(
                l10n.backupRecentNone(backupFileName(now)),
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
              ),
            ),
          ],
          SettingsGroup(
            label: '',
            children: [
              SettingsRow(
                icon: AppIcons.settingsBackupRestore,
                title: l10n.backupRestoreRowTitle,
                subtitle: l10n.backupOpenRestoreSubtitle,
                trailing: Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant),
                onTap: () => Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => const RestorePage())),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BackUpNowButton extends StatelessWidget {
  const _BackUpNowButton({
    required this.isBusy,
    required this.onPressed,
    this.isSmall = false,
    this.isFullWidth = false,
  });

  final bool isBusy;
  final VoidCallback onPressed;
  final bool isSmall;
  final bool isFullWidth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final button = PillButton(
      label: isBusy ? l10n.backupNowBusy : l10n.backupNow,
      icon: isBusy ? null : AppIcons.backup,
      height: isSmall ? settingsSubPageSmallButtonHeight : null,
      onPressed: isBusy ? null : onPressed,
    );
    if (isFullWidth) return SizedBox(width: double.infinity, child: button);
    return Align(alignment: AlignmentDirectional.centerStart, child: button);
  }
}

/// The card at the top: failed, no backups yet, backed up, or automatic backup off.
class _StatusCard extends ConsumerWidget {
  const _StatusCard({required this.state, required this.now, required this.onBackUpNow});

  final BackupState state;
  final DateTime now;
  final VoidCallback onBackUpNow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final settings = state.settings;
    final folder = settings.folder?.label ?? '';
    final latest = state.backups.firstOrNull;
    if (state.hasFailed) {
      return BackupCard(
        icon: AppIcons.folderOff,
        title: l10n.backupStatusFailedTitle,
        body: l10n.backupStatusFailedBody(folder),
        background: colors.errorContainer,
        foreground: colors.onErrorContainer,
        style: BackupCardStyle.alert,
        actions: [
          PillButton(
            label: l10n.backupChooseFolder,
            icon: AppIcons.folderOpen,
            style: PillButtonStyle.filledError,
            height: AppSizes.pillButtonErrorCardHeight,
            onPressed: ref.read(backupViewModelProvider.notifier).chooseFolder,
          ),
          PillButton(
            label: state.isBackingUp ? l10n.backupNowBusy : l10n.backupTryAgain,
            style: PillButtonStyle.outline,
            height: AppSizes.pillButtonErrorCardHeight,
            onPressed: state.isBackingUp ? null : onBackUpNow,
          ),
        ],
      );
    }
    if (latest == null) {
      return BackupCard(
        icon: AppIcons.cloudOff,
        title: l10n.backupStatusNoneTitle,
        body: !settings.isAutomatic
            ? l10n.backupStatusNoneOffBody
            : settings.folder == null
            ? l10n.backupStatusNoneNoFolderBody
            : l10n.backupStatusNoneAutoBody,
        background: colors.surfaceContainerHigh,
        foreground: colors.onSurface,
        // Design `.stg-none` (tonal-settings-more.css:14-16): muted icon and text.
        iconColor: colors.onSurfaceVariant,
        bodyColor: colors.onSurfaceVariant,
        actions: [
          _BackUpNowButton(isBusy: state.isBackingUp, onPressed: onBackUpNow, isSmall: true),
        ],
      );
    }
    final madeAt = backupTimeOf(latest.name) ?? latest.modifiedAt ?? now;
    return BackupCard(
      icon: settings.isAutomatic ? AppIcons.verifiedUser : AppIcons.gppMaybe,
      title: settings.isAutomatic ? l10n.backupStatusSafeTitle : l10n.backupStatusOffTitle,
      body: l10n.backupStatusLastBody(backupWhen(context, madeAt, now), folder),
      // Automatic backup off is the amber caution card (design `stg-safe off`).
      background: settings.isAutomatic
          ? colors.secondaryContainer
          : AppColors.of(context).cautionContainer,
      foreground: settings.isAutomatic
          ? colors.onSecondaryContainer
          : AppColors.of(context).onCautionContainer,
    );
  }
}

/// A backup in the folder: when · file name · size. Tapping it opens "Restore this backup?".
/// The copy saved just before a restore says so ("Today, 14:48 · Before restore").
class BackupFileRow extends ConsumerWidget {
  const BackupFileRow({super.key, required this.file, required this.now});

  final FolderFile file;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final madeAt = backupTimeOf(file.name) ?? file.modifiedAt ?? now;
    return SettingsRow(
      icon: AppIcons.description,
      title: isBeforeRestoreBackup(file.name)
          ? l10n.backupBeforeRestoreTitle(backupWhen(context, madeAt, now))
          : backupWhen(context, madeAt, now),
      subtitle: l10n.backupFileDetails(file.name, backupSize(l10n, file.sizeBytes)),
      trailing: Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant),
      onTap: () =>
          runRestoreFlow(context, ref, () => ref.read(restoreActionsProvider).openFromFolder(file)),
    );
  }
}
