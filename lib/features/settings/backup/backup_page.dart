import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:music_player/core/glass/glass.dart';
import '../../../core/clock.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../core/widgets/page_bar.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/backup/backup_file_names.dart';
import '../../../data/backup/full_backup_file_names.dart';
import '../../../data/providers.dart' show tuningProvider;
import '../../../data/settings/backup_settings_store.dart';
import '../../../platform/backup_folder_service.dart';
import 'backup_view_model.dart';
import '../settings_parts.dart';
import 'backup_widgets.dart';
import 'backup_wording.dart';
import 'full_backup_view_model.dart';
import 'full_backup_widgets.dart';
import 'restore_actions.dart';
import 'restore_flow.dart';
import 'restore_page.dart';
import 'song_restore_on_page.dart';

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
    if (!await ref.read(fullBackupViewModelProvider.notifier).isWanted()) return _backUpSmall();
    if (mounted) await startFullBackup(context, ref);
  }

  /// Without the songs.
  Future<void> _backUpSmall() async {
    final l10n = AppLocalizations.of(context);
    final result = await ref.read(backupViewModelProvider.notifier).backUpNow();
    if (!mounted) return;
    switch (result) {
      case BackupSaved(:final fileName, :final folderLabel):
        showAppSnackBar(context, message: l10n.backupSavedSnack(folderLabel, fileName));
      case BackupNotSaved(:final folderLabel):
        showAppSnackBar(context, message: l10n.backupFailedSnack(folderLabel));
      case BackupNothingToSave():
        showAppSnackBar(context, message: l10n.backupNothingToSaveSnack);
      case BackupUnchanged():
        showAppSnackBar(context, message: l10n.backupUnchangedSnack);
      case BackupFolderNotPicked() || BackupAlreadyRunning():
        break;
    }
  }

  /// After a failed backup, a new folder gets one at once.
  Future<void> _chooseFolder() async {
    final before = ref.read(backupViewModelProvider);
    if (!await ref.read(backupViewModelProvider.notifier).chooseFolder()) return;
    if (before.hasFailed) return _backUpSmall();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final folder = ref.read(backupViewModelProvider).settings.folder?.label ?? '';
    showAppSnackBar(
      context,
      message: before.settings.folder == null
          ? l10n.backupFolderPickedSnack(folder)
          : l10n.backupFolderChangedSnack(folder),
    );
  }

  String _automaticSubtitle(AppLocalizations l10n, BackupSettings settings, int keepCount) {
    final hasFolder = settings.folder != null;
    if (!settings.isAutomatic) {
      return hasFolder ? l10n.backupAutoOffSubtitle : l10n.backupAutoOffNoFolderSubtitle;
    }
    if (!hasFolder) return l10n.backupAutoNoFolderSubtitle;
    return settings.interval == BackupInterval.daily
        ? l10n.backupAutoDailySubtitle(keepCount)
        : l10n.backupAutoWeeklySubtitle(keepCount);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(backupViewModelProvider);
    final viewModel = ref.read(backupViewModelProvider.notifier);
    final settings = state.settings;
    final keepCount = ref.watch(tuningProvider).backup.keepCount;
    final now = ref.watch(clockProvider).now();
    final hasBackups = state.allBackups.isNotEmpty;
    final full = ref.watch(fullBackupViewModelProvider);
    final page = PageScaffold(
      title: l10n.backupPageTitle,
      body: PageListView(
        children: [
          const SizedBox(height: AppSpacing.xs),
          const SongRestoreCard(),
          if (full.hasCard)
            FullBackupCard(state: full, folderLabel: settings.folder?.label ?? '')
          else if (state.isLoaded)
            _StatusCard(
              state: state,
              isBusy: state.isBackingUp || full.isBusy,
              now: now,
              // "Try again" is for the backup that failed, which had no songs.
              onBackUpNow: state.hasFailed ? _backUpSmall : _backUpNow,
              onChooseFolder: _chooseFolder,
            ),
          SettingsGroup(
            label: l10n.backupAutoHeader,
            children: [
              SettingsSwitchRow(
                icon: AppIcons.backup,
                title: l10n.backupAutoSwitch,
                subtitle: _automaticSubtitle(l10n, settings, keepCount),
                value: settings.isAutomatic,
                onChanged: viewModel.setAutomatic,
              ),
              if (settings.isAutomatic)
                OptionRow(
                  icon: AppIcons.eventRepeat,
                  title: l10n.backupHowOften,
                  below: GlassChoice<BackupInterval>(
                    fillsWidth: false,
                    semanticLabel: l10n.backupHowOften,
                    options: [
                      (BackupInterval.daily, l10n.backupEveryDay),
                      (BackupInterval.weekly, l10n.backupEveryWeek),
                    ],
                    picked: settings.interval,
                    onPicked: viewModel.setInterval,
                  ),
                ),
              _FolderRow(state: state, onChoose: _chooseFolder),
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
              ownSounds: state.ownSoundCount,
              ownProgressions: counts.ownProgressions,
              notes: counts.notes,
              analysis: (
                value: counts.analysedSongs == 0
                    ? l10n.backupAnalysisNone
                    : l10n.backupAnalysisSongs(counts.analysedSongs),
                note: null,
              ),
              chords: (
                value: counts.chordSongs == 0
                    ? l10n.backupChordsNone
                    : l10n.backupChordsSongs(counts.chordSongs),
                note: null,
              ),
            ),
          BackupNote(full.isOn ? l10n.fullBackupMusicCopied : l10n.backupMusicNotCopied),
          if (full.isOffered) FullBackupSwitch(state: full),
          if (full.isOn || full.hasCard || (hasBackups && !state.hasFailed))
            // Design `.stg-btnrow` (tonal-settings.css:48-49): full width, padding 16 16 8.
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.listSide,
                AppSpacing.lg,
                AppSpacing.listSide,
                AppSpacing.sm,
              ),
              child: _BackUpNowButton(
                isBusy: state.isBackingUp || full.isBusy,
                onPressed: _backUpNow,
                isFullWidth: true,
              ),
            ),
          if (hasBackups)
            SettingsGroup(
              label: l10n.backupRecentHeader,
              children: [for (final file in state.allBackups) BackupFileRow(file: file, now: now)],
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
              child: WholeWords(
                child: Text(
                  l10n.backupRecentNone(backupFileName(now)),
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
                ),
              ),
            ),
          ],
          SettingsGroup(
            label: '',
            children: [
              OptionRow(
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
    return FullBackupEnds(child: page);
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
      isSmall: isSmall,
      height: isSmall ? settingsSubPageSmallButtonHeight : null,
      onPressed: isBusy ? null : onPressed,
    );
    if (isFullWidth) return SizedBox(width: double.infinity, child: button);
    return Align(alignment: AlignmentDirectional.centerStart, child: button);
  }
}

/// The backup folder and the button that changes it. With very large text the button moves below
/// the folder's name (design `.stg-bfolder { flex-wrap: wrap }`).
class _FolderRow extends StatelessWidget {
  const _FolderRow({required this.state, required this.onChoose});

  final BackupState state;
  final VoidCallback onChoose;

  /// From this text scale on the folder's name would be narrower than the design's 130.
  static const double _wrapsFromTextScale = 1.5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folder = state.settings.folder;
    final button = PillButton(
      label: folder == null ? l10n.backupFolderChoose : l10n.backupFolderChange,
      style: PillButtonStyle.outline,
      isSmall: true,
      height: settingsSubPageSmallButtonHeight,
      onPressed: onChoose,
    );
    final isWrapped = MediaQuery.textScalerOf(context).scale(1) >= _wrapsFromTextScale;
    return OptionRow(
      icon: folder == null || state.hasFailed ? AppIcons.folderOff : AppIcons.folder,
      title: folder?.label ?? l10n.backupFolderNone,
      subtitle: state.hasFailed ? l10n.backupFolderCantSave : l10n.backupFolderSubtitle,
      trailing: isWrapped ? null : button,
      below: isWrapped ? button : null,
    );
  }
}

/// The card at the top: failed, no folder yet, no backups yet, backed up, or automatic backup off.
class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.state,
    required this.isBusy,
    required this.now,
    required this.onBackUpNow,
    required this.onChooseFolder,
  });

  final BackupState state;
  final bool isBusy;
  final DateTime now;
  final VoidCallback onBackUpNow;
  final VoidCallback onChooseFolder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final settings = state.settings;
    final folder = settings.folder?.label ?? '';
    final hasFolder = settings.folder != null;
    final latest = state.allBackups.firstOrNull;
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
            isSmall: true,
            height: AppSizes.pillButtonErrorCardHeight,
            onPressed: onChooseFolder,
          ),
          PillButton(
            label: isBusy ? l10n.backupNowBusy : l10n.backupTryAgain,
            style: PillButtonStyle.outline,
            isSmall: true,
            height: AppSizes.pillButtonErrorCardHeight,
            onPressed: isBusy ? null : onBackUpNow,
          ),
        ],
      );
    }
    if (latest == null) {
      return BackupCard(
        icon: AppIcons.cloudOff,
        title: l10n.backupStatusNoneTitle,
        body: !hasFolder
            ? l10n.backupStatusNoneNoFolderBody
            : settings.isAutomatic
            ? l10n.backupStatusNoneAutoBody
            : l10n.backupStatusNoneOffBody,
        background: colors.surfaceContainerHigh,
        foreground: colors.onSurface,
        // Design `.stg-none` (tonal-settings-more.css:14-16): muted icon and text.
        iconColor: colors.onSurfaceVariant,
        bodyColor: colors.onSurfaceVariant,
        actions: [
          if (hasFolder)
            _BackUpNowButton(isBusy: isBusy, onPressed: onBackUpNow, isSmall: true)
          else
            PillButton(
              label: l10n.backupChooseFolder,
              icon: AppIcons.folderOpen,
              isSmall: true,
              height: settingsSubPageSmallButtonHeight,
              onPressed: onChooseFolder,
            ),
        ],
      );
    }
    final madeAt =
        backupTimeOf(latest.name) ?? fullBackupTimeOf(latest.name) ?? latest.modifiedAt ?? now;
    return BackupCard(
      icon: settings.isAutomatic ? AppIcons.verifiedUser : AppIcons.gppMaybe,
      isIconFilled: true,
      title: settings.isAutomatic ? l10n.backupStatusSafeTitle : l10n.backupStatusOffTitle,
      body: l10n.backupStatusLastBody(backupWhen(context, madeAt, now, isInSentence: true), folder),
      // Automatic backup off is the amber caution card (design `stg-safe off`).
      background: settings.isAutomatic
          ? colors.secondaryContainer
          : AppColors.of(context).cautionContainer,
      foreground: settings.isAutomatic
          ? colors.onSecondaryContainer
          : AppColors.of(context).onCautionContainer,
      iconColor: settings.isAutomatic && Theme.of(context).brightness == Brightness.light
          ? colors.primary
          : null,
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
    if (isFullBackupFileName(file.name)) return FullBackupFileRow(file: file, now: now);
    final madeAt = backupTimeOf(file.name) ?? file.modifiedAt ?? now;
    return OptionRow(
      icon: AppIcons.task,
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
