import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/artist_name.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/save_or_tell.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/backup/full_backup_file_names.dart';
import '../../../data/backup/full_backup_service.dart';
import '../../../platform/backup_folder_service.dart';
import '../../../platform/full_backup_service.dart';
import '../settings_parts.dart';
import 'backup_view_model.dart';
import 'backup_widgets.dart';
import 'backup_wording.dart';
import 'full_backup_view_model.dart';
import 'restore_actions.dart';
import 'restore_flow.dart';

/// The backup with all songs goes to the backup folder; asks for one first when none is picked.
Future<void> startFullBackup(BuildContext context, WidgetRef ref) async {
  final messenger = ScaffoldMessenger.of(context);
  final fullBackup = ref.read(fullBackupViewModelProvider.notifier);
  final hasFolder = ref.read(backupViewModelProvider).settings.folder != null;
  if (!hasFolder && !await ref.read(backupViewModelProvider.notifier).chooseFolder()) return;
  final start = await fullBackup.start();
  if (!messenger.mounted) return;
  final l10n = AppLocalizations.of(messenger.context);
  if (start == FullBackupStart.noSongs) {
    showAppSnackBarOn(messenger, message: l10n.fullBackupNoSongsSnack);
  } else if (start == FullBackupStart.alreadyRunning) {
    // The button rests during a backup, so this is a restore.
    showAppSnackBarOn(messenger, message: l10n.songRestoreBusySnack);
  }
}

/// The message about [end], on any page.
String fullBackupEndMessage(AppLocalizations l10n, FullBackupEnd end) => switch (end) {
  FullBackupSaved(:final leftOut) when leftOut.isNotEmpty => l10n.fullBackupLeftOutTitle(
    leftOut.length,
  ),
  final FullBackupSaved saved => _savedMessage(l10n, saved),
  FullBackupStopped() => l10n.fullBackupStoppedSnack,
  FullBackupCutOff() => l10n.fullBackupCutOffSnack,
  _ => _cardTitle(l10n, end),
};

String _savedMessage(AppLocalizations l10n, FullBackupSaved saved) =>
    l10n.fullBackupSavedSnack(saved.songCount, saved.folder?.label ?? '', saved.fileName);

String _cardTitle(AppLocalizations l10n, FullBackupEnd end) => switch (end) {
  FullBackupNoRoom() => l10n.fullBackupNoRoomTitle,
  FullBackupCardLimit() => l10n.fullBackupCardLimitTitle,
  FullBackupCutOff() => l10n.fullBackupCutOffTitle,
  _ => l10n.fullBackupFailedTitle,
};

/// "Include your songs", above "Back up now".
class FullBackupSwitch extends ConsumerWidget {
  const FullBackupSwitch({super.key, required this.state});

  final FullBackupViewState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SettingsGroup(
      label: '',
      children: [
        SettingsSwitchRow(
          icon: AppIcons.libraryMusic,
          title: l10n.fullBackupSwitch,
          subtitle: l10n.fullBackupSwitchSubtitle(backupSize(l10n, state.songs?.bytes ?? 0)),
          value: state.isChosen,
          onChanged: (isOn) => unawaited(
            saveOrTell(
              context,
              () => ref.read(fullBackupViewModelProvider.notifier).choose(includesSongs: isOn),
            ),
          ),
        ),
      ],
    );
  }
}

/// In place of the status card: how far the backup is, with Stop, or why there is none.
class FullBackupCard extends ConsumerWidget {
  const FullBackupCard({super.key, required this.state, required this.folderLabel});

  final FullBackupViewState state;

  /// The picked folder, for an end that does not know its own.
  final String folderLabel;

  static const int _wholePercent = 100;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (state.job) {
    final FullBackupRunning running => _running(context, ref, running),
    final FullBackupEnd end => _ended(context, ref, end),
    null => const SizedBox.shrink(),
  };

  Widget _running(BuildContext context, WidgetRef ref, FullBackupRunning running) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return BackupCard(
      icon: AppIcons.backup,
      title: l10n.fullBackupRunningTitle,
      body: l10n.fullBackupRunningBody(running.songsDone, running.songCount, running.percent),
      progress: running.percent / _wholePercent,
      background: colors.secondaryContainer,
      foreground: colors.onSecondaryContainer,
      actions: [
        PillButton(
          label: l10n.chordsStop,
          style: PillButtonStyle.outline,
          isSmall: true,
          height: settingsSubPageSmallButtonHeight,
          onPressed: state.isStopping
              ? null
              : () => unawaited(ref.read(fullBackupViewModelProvider.notifier).stop()),
        ),
      ],
    );
  }

  Widget _ended(BuildContext context, WidgetRef ref, FullBackupEnd end) {
    final l10n = AppLocalizations.of(context);
    final folder = end.folder?.label ?? folderLabel;
    final needsFolder =
        end is FullBackupNoRoom || end is FullBackupCardLimit || end is FullBackupFolderGone;
    Future<void> again() async {
      if (needsFolder && !await ref.read(backupViewModelProvider.notifier).chooseFolder()) return;
      if (context.mounted) await startFullBackup(context, ref);
    }

    return BackupCard(
      icon: switch (end) {
        FullBackupNoRoom() => AppIcons.storage,
        FullBackupCardLimit() => AppIcons.sdCard,
        FullBackupFolderGone() => AppIcons.folderOff,
        _ => AppIcons.errorIcon,
      },
      title: _cardTitle(l10n, end),
      body: switch (end) {
        FullBackupNoRoom(:final neededBytes, :final freeBytes?) => l10n.fullBackupNoRoomBody(
          backupSize(l10n, neededBytes),
          folder,
          backupSize(l10n, freeBytes),
        ),
        FullBackupNoRoom(:final neededBytes) => l10n.fullBackupNoRoomUnknownBody(
          backupSize(l10n, neededBytes),
          folder,
        ),
        FullBackupCardLimit(:final neededBytes) => l10n.fullBackupCardLimitBody(
          backupSize(l10n, neededBytes),
        ),
        FullBackupFolderGone() => l10n.fullBackupFolderGoneBody(folder),
        FullBackupNoSongReadable() => l10n.fullBackupNoSongReadableBody,
        FullBackupCutOff() => l10n.fullBackupCutOffBody,
        _ => l10n.fullBackupFailedBody,
      },
      background: context.colors.errorContainer,
      foreground: context.colors.onErrorContainer,
      style: BackupCardStyle.alert,
      actions: [
        PillButton(
          label: state.isStarting
              ? l10n.backupNowBusy
              : needsFolder
              ? l10n.backupChooseFolder
              : end is FullBackupCutOff
              ? l10n.backupNow
              : l10n.backupTryAgain,
          icon: needsFolder && !state.isStarting ? AppIcons.folderOpen : null,
          style: PillButtonStyle.filledError,
          isSmall: true,
          height: AppSizes.pillButtonErrorCardHeight,
          onPressed: state.isStarting ? null : () => unawaited(again()),
        ),
      ],
    );
  }
}

/// A backup with songs in the folder. Tapping it opens "Restore this backup?", which can take a moment.
class FullBackupFileRow extends ConsumerStatefulWidget {
  const FullBackupFileRow({super.key, required this.file, required this.now});

  final FolderFile file;
  final DateTime now;

  @override
  ConsumerState<FullBackupFileRow> createState() => _FullBackupFileRowState();
}

class _FullBackupFileRowState extends ConsumerState<FullBackupFileRow> {
  static const double _spinnerSize = 24;
  static const double _spinnerWidth = 3;

  bool _isOpening = false;

  Future<RestoreOpening?> _open() async {
    setState(() => _isOpening = true);
    try {
      return await ref.read(restoreActionsProvider).openFromFolder(widget.file);
    } finally {
      if (mounted) setState(() => _isOpening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final FullBackupFileRow(:file, :now) = widget;
    final madeAt = fullBackupTimeOf(file.name) ?? file.modifiedAt ?? now;
    return OptionRow(
      icon: AppIcons.libraryMusic,
      title: l10n.fullBackupRowTitle(backupWhen(context, madeAt, now)),
      subtitle: l10n.backupFileDetails(file.name, backupSize(l10n, file.sizeBytes)),
      trailing: _isOpening
          ? const SizedBox.square(
              dimension: _spinnerSize,
              child: CircularProgressIndicator(strokeWidth: _spinnerWidth),
            )
          : Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant),
      onTap: () {
        if (!_isOpening) unawaited(runRestoreFlow(context, ref, _open));
      },
    );
  }
}

/// Around the Backup page: tells how a full backup ended while the page shows. On other pages
/// lib/app does it, so this says where the page is ([FullBackupViewModel.pagePlace]).
class FullBackupEnds extends ConsumerStatefulWidget {
  const FullBackupEnds({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<FullBackupEnds> createState() => _FullBackupEndsState();
}

class _FullBackupEndsState extends ConsumerState<FullBackupEnds> {
  /// Lets the message be seen before the sheet covers it (design: 900).
  static const Duration _sheetWait = Duration(milliseconds: 900);

  late final FullBackupViewModel _viewModel = ref.read(fullBackupViewModelProvider.notifier);
  late final AppLifecycleListener _lifecycle;

  /// The end whose card the user has had in front of them.
  FullBackupEnd? _seenCard;

  /// The end whose sheet is open or about to open.
  FullBackupEnd? _sheetEnd;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _tell);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_viewModel.refresh()));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isOnShow = ModalRoute.isCurrentOf(context) ?? true;
    _viewModel.pagePlace = isOnShow ? BackupPagePlace.onShow : BackupPagePlace.covered;
    if (isOnShow) WidgetsBinding.instance.addPostFrameCallback((_) => _tell());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _viewModel.pagePlace = BackupPagePlace.closed;
    // Not now: no provider may change while the page is taken down.
    if (_seenCard case final end?) scheduleMicrotask(() => _viewModel.forget(end));
    super.dispose();
  }

  void _tell() {
    if (!mounted || _viewModel.pagePlace != BackupPagePlace.onShow || !isAppInFront()) return;
    final end = ref.read(fullBackupViewModelProvider).end;
    if (end == null) return;
    final l10n = AppLocalizations.of(context);
    if (end is FullBackupSaved || end is FullBackupStopped) {
      if (_viewModel.claimMessage(end)) {
        showAppSnackBar(context, message: fullBackupEndMessage(l10n, end));
      }
      if (isToldByMessage(end)) {
        unawaited(_viewModel.forget(end));
      } else if (end is FullBackupSaved) {
        unawaited(_showLeftOut(end));
      }
      return;
    }
    // The card tells it.
    _viewModel.claimMessage(end);
    _seenCard = end;
  }

  Future<void> _showLeftOut(FullBackupSaved end) async {
    if (identical(_sheetEnd, end)) return;
    _sheetEnd = end;
    await Future<void>.delayed(_sheetWait);
    if (!mounted || _viewModel.pagePlace != BackupPagePlace.onShow) {
      // Once the page shows again, or by the message on another page.
      _sheetEnd = null;
      _viewModel.giveBack(end);
      return;
    }
    final artists = await _artistsOf(end);
    if (!mounted) return _viewModel.giveBack(end);
    await showAppBottomSheet<void>(
      context: context,
      builder: (_) => FullBackupLeftOutSheet(songs: end.leftOut, artists: artists),
    );
    await _viewModel.forget(end);
  }

  Future<Map<String, String>> _artistsOf(FullBackupSaved end) async {
    try {
      return await _viewModel.artistsOf(end.leftOut);
    } on Exception catch (error) {
      debugPrint('No artists for the songs left out: $error');
      return const {};
    }
  }

  /// The card is at the top; "Back up now" is far below it.
  void _showTop() {
    final scroll = PrimaryScrollController.maybeOf(context);
    if (scroll == null || !scroll.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) return scroll.jumpTo(0);
    unawaited(scroll.animateTo(0, duration: AppMotion.chordTable, curve: Curves.easeOut));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      fullBackupViewModelProvider.select((state) => (state.job.runtimeType, state.hasCard)),
      (_, _) {
        final state = ref.read(fullBackupViewModelProvider);
        if (state.hasCard) _showTop();
        if (state.job is FullBackupSaved) {
          unawaited(ref.read(backupViewModelProvider.notifier).refresh());
        }
      },
    );
    ref.listen(fullBackupViewModelProvider.select((state) => state.end), (_, _) => _tell());
    return widget.child;
  }
}

/// Nobody reads a message while the screen is off or another app shows.
bool isAppInFront() => switch (WidgetsBinding.instance.lifecycleState) {
  null || AppLifecycleState.resumed => true,
  _ => false,
};

/// "Backup saved, but 3 songs are missing from it": the songs that could not be read.
class FullBackupLeftOutSheet extends StatefulWidget {
  const FullBackupLeftOutSheet({super.key, required this.songs, this.artists = const {}});

  final List<FullBackupLeftOut> songs;

  /// By the song's path.
  final Map<String, String> artists;

  /// Up to this many songs all show. A longer list starts with [firstSongs].
  static const int mostSongsShown = 5;
  static const int firstSongs = 3;

  @override
  State<FullBackupLeftOutSheet> createState() => _FullBackupLeftOutSheetState();
}

class _FullBackupLeftOutSheetState extends State<FullBackupLeftOutSheet> {
  static const double _rowHeight = 56;

  bool _isShowingAll = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final songs = widget.songs;
    final hasShowAll = songs.length > FullBackupLeftOutSheet.mostSongsShown && !_isShowingAll;
    return BottomSheetFrame(
      title: l10n.fullBackupLeftOutTitle(songs.length),
      subtitle: l10n.fullBackupLeftOutBody(songs.length),
      footer: SheetActions(
        children: [
          PillButton(label: l10n.backupDone, onPressed: () => Navigator.of(context).pop()),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OptionList(
            bottom: hasShowAll ? ActionRows.gapToCard : AppSpacing.lg,
            children: [
              for (final song in hasShowAll ? songs.take(FullBackupLeftOutSheet.firstSongs) : songs)
                OptionRow(
                  icon: AppIcons.musicOff,
                  title: l10n.backupMissingSong(
                    song.title,
                    shownArtist(widget.artists[song.path], l10n.unknownArtist),
                  ),
                  minHeight: _rowHeight,
                ),
            ],
          ),
          if (hasShowAll)
            ListMoreButton(
              icon: AppIcons.expandMore,
              label: l10n.backupMissingShowAll(songs.length),
              isInSheet: true,
              onPressed: () => setState(() => _isShowingAll = true),
            ),
        ],
      ),
    );
  }
}
