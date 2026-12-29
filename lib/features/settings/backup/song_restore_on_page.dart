import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pill_button.dart';
import '../settings_parts.dart';
import 'backup_widgets.dart';
import 'full_backup_widgets.dart' show isAppInFront;
import 'song_restore_sheet.dart';
import 'song_restore_stage.dart';
import 'song_restore_view_model.dart';

/// At the top of the Backup and Restore pages while a restore with songs runs; its sheet may be closed.
/// Nothing at other times.
class SongRestoreCard extends ConsumerWidget {
  const SongRestoreCard({super.key});

  static const int _wholePercent = 100;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final stage = ref.watch(songRestoreViewModelProvider);
    if (stage == null || !stage.isBusy) return const SizedBox.shrink();
    final bringing = stage is BringingSongsBack ? stage : null;
    return BackupCard(
      icon: AppIcons.settingsBackupRestore,
      title: bringing == null ? l10n.songRestoreFinishingTitle : l10n.songRestoreRunningTitle,
      body: bringing == null
          ? l10n.songRestoreCheckingBody
          : songRestoreProgressText(l10n, bringing.progress),
      progress: bringing == null ? null : bringing.progress.percent / _wholePercent,
      background: context.colors.secondaryContainer,
      foreground: context.colors.onSecondaryContainer,
      actions: [
        if (bringing != null)
          PillButton(
            label: l10n.chordsStop,
            style: PillButtonStyle.outline,
            isSmall: true,
            height: settingsSubPageSmallButtonHeight,
            onPressed: bringing.isStopping
                ? null
                : () => unawaited(ref.read(songRestoreViewModelProvider.notifier).stop()),
          ),
      ],
    );
  }
}

/// Around the Restore page: opens the sheet about playlists that wait when the page opens, and the end
/// of a restore while the page shows. On other pages lib/app tells it.
class SongRestoreEnds extends ConsumerStatefulWidget {
  const SongRestoreEnds({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SongRestoreEnds> createState() => _SongRestoreEndsState();
}

class _SongRestoreEndsState extends ConsumerState<SongRestoreEnds> {
  late final SongRestoreViewModel _viewModel = ref.read(songRestoreViewModelProvider.notifier);
  late final AppLifecycleListener _lifecycle;

  /// The page has just opened, so it asks again what was asked before.
  bool _hasJustOpened = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _tell);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _viewModel.lookForWaiting();
      _tell();
      _hasJustOpened = false;
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _viewModel.isRestorePageOnShow = ModalRoute.isCurrentOf(context) ?? true;
    if (!_viewModel.isRestorePageOnShow) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _tell());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _viewModel.isRestorePageOnShow = false;
    super.dispose();
  }

  void _tell() {
    if (!mounted || !_viewModel.isRestorePageOnShow || !isAppInFront()) return;
    final stage = _viewModel.stage;
    if (stage == null || !stage.hasSheetToShow || _viewModel.isSheetOpen) return;
    if (_viewModel.wasTold(stage) && !_hasJustOpened) return;
    _viewModel.claim(stage);
    unawaited(showSongRestoreSheet(context, _viewModel));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(songRestoreViewModelProvider, (_, _) => _tell());
    return widget.child;
  }
}
