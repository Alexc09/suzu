import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/section_header.dart';

import 'library_scan_state.dart';
import 'library_scan_status_line.dart';
import 'library_scan_view_model.dart';
import 'music_access_lost_banner.dart';
import 'music_folder_checklist.dart';
import 'music_folders_leave_sheet.dart';
import 'music_folder_picker_state.dart';
import 'music_folder_picker_view_model.dart';

/// Settings › Music folders (spec §4.21): a summary card, Rescan, and the folder checklist.
/// "Places to look for music" and "Add a folder" need Android's folder picker, which the bridge
/// does not offer yet, so they are left out.
///
/// Ticking a box never moves the list: the summary card shows the library as it is, and the
/// "Rescan with these folders" bar appears at the bottom (review R1-C05). Back with ticks not
/// rescanned yet asks first (R1-C06).
class MusicFoldersPage extends ConsumerWidget {
  const MusicFoldersPage({super.key});

  /// The design shows the first 8 folders, then "Show all N folders".
  static const int collapsedFolderCount = 8;

  Future<void> _onBack(BuildContext context, WidgetRef ref, MusicFolderPickerLoaded loaded) async {
    final choice = await showMusicFoldersLeaveSheet(
      context,
      songCountAfterRescan: loaded.tickedSongCount,
    );
    if (choice == null || !context.mounted) return;
    if (choice == MusicFoldersLeaveChoice.rescan) {
      await ref.read(musicFolderPickerProvider.notifier).saveAndScan();
    }
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final picker = ref.watch(musicFolderPickerProvider);
    final pending = switch (picker) {
      final MusicFolderPickerLoaded loaded when loaded.hasUnsavedChanges => loaded,
      _ => null,
    };
    return PopScope(
      canPop: pending == null || pending.tickedPaths.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && pending != null) _onBack(context, ref, pending);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: AppSizes.topBarHeight,
          title: Text(l10n.libraryScanFoldersPageTitle, style: context.appText.pageBarTitle),
        ),
        bottomNavigationBar: pending == null ? null : _PendingBar(loaded: pending),
        body: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: MusicAccessLostBanner()),
            if (picker case final MusicFolderPickerLoaded loaded
                when loaded.folders.isNotEmpty) ...[
              SliverToBoxAdapter(child: _SummaryCard(loaded: loaded)),
              SliverToBoxAdapter(child: _RescanArea(loaded: loaded)),
              SliverToBoxAdapter(
                child: SectionHeader(title: l10n.libraryScanFoldersHeader(loaded.folders.length)),
              ),
            ],
            const MusicFolderChecklist(collapsedCount: collapsedFolderCount),
            SliverToBoxAdapter(
              child: SizedBox(
                height:
                    (pending == null ? MediaQuery.paddingOf(context).bottom : 0) + AppSpacing.xl,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.loaded});

  final MusicFolderPickerLoaded loaded;

  static const double _bigNumberSize = 44;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final onCard = colors.onSecondaryContainer;
    // The library as it is now; the bar at the bottom shows the count after a rescan.
    final songCount = loaded.savedSongCount;
    final skippedFolderCount = loaded.savedSkippedFolderCount;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.xs,
        AppSpacing.listSide,
        AppSpacing.lg,
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide, vertical: 18),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$songCount',
              style: textTheme.displaySmall?.copyWith(fontSize: _bigNumberSize, color: onCard),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.libraryScanSummaryLabel(songCount),
              style: textTheme.titleSmall?.copyWith(color: onCard),
            ),
            const SizedBox(height: 6),
            Text(
              skippedFolderCount == 0
                  ? l10n.libraryScanSummaryAll(loaded.folders.length)
                  : l10n.libraryScanSummarySkipped(
                      skippedFolderCount,
                      loaded.savedSkippedSongCount,
                    ),
              style: context.appText.note.copyWith(color: onCard),
            ),
            if (skippedFolderCount > 0) ...[
              const SizedBox(height: AppSpacing.md),
              PillButton(
                label: l10n.libraryScanTickAll,
                icon: AppIcons.doneAll,
                style: PillButtonStyle.outline,
                isSmall: true,
                onPressed: ref.read(musicFolderPickerProvider.notifier).tickAll,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Rescan library" and the scan's status line. While ticks wait for a rescan the button is
/// off (the bar at the bottom rescans with them), but keeps its place.
class _RescanArea extends ConsumerWidget {
  const _RescanArea({required this.loaded});

  final MusicFolderPickerLoaded loaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isScanning = ref.watch(libraryScanProvider.select((s) => s is LibraryScanRunning));
    final canRescan = !isScanning && !loaded.hasUnsavedChanges;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
            child: PillButton(
              label: l10n.libraryScanRescan,
              icon: AppIcons.refresh,
              style: PillButtonStyle.tonal,
              onPressed: canRescan ? ref.read(libraryScanProvider.notifier).scan : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const LibraryScanStatusLine(showsIdle: false),
        ],
      ),
    );
  }
}

/// The bar at the bottom while ticks wait for a rescan: "109 songs after a rescan" (or "Tick
/// at least one folder.") and "Rescan with these folders".
class _PendingBar extends ConsumerWidget {
  const _PendingBar({required this.loaded});

  final MusicFolderPickerLoaded loaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isScanning = ref.watch(libraryScanProvider.select((s) => s is LibraryScanRunning));
    final hasTicks = loaded.tickedPaths.isNotEmpty;
    return Material(
      color: colors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            AppSpacing.md,
            AppSpacing.listSide,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    hasTicks
                        ? l10n.libraryScanSongsAfterRescan(loaded.tickedSongCount)
                        : l10n.libraryScanNoFolderTicked,
                    style: context.appText.note.copyWith(color: colors.primary),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              PillButton(
                label: l10n.libraryScanRescanToApply,
                icon: AppIcons.refresh,
                onPressed: hasTicks && !isScanning
                    ? ref.read(musicFolderPickerProvider.notifier).saveAndScan
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
