import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/section_header.dart';
import '../../core/widgets/page_bar.dart';

import 'library_scan_state.dart';
import 'library_scan_status_line.dart';
import 'library_scan_view_model.dart';
import 'music_access_lost_banner.dart';
import 'music_folder_checklist.dart';
import 'music_folders_leave_sheet.dart';
import 'music_folder_picker_state.dart';
import 'music_folder_picker_view_model.dart';
import 'music_places_groups.dart';

/// Settings › Music folders (spec §4.21): a summary card, Rescan, and the folder checklist.
/// "Places to look for music" (Music, Download and the folders the user added) sit above the
/// checklist.
///
/// Ticking a box never moves the list or covers a row: the summary card shows the library as
/// it is, and the rescan bar always sits at the bottom; a tick only changes its words and
/// button (review R1-C05). Back with ticks not rescanned yet asks first (R1-C06).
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
      child: PageScaffold(
        title: l10n.libraryScanFoldersPageTitle,
        bottomBar: switch (picker) {
          final MusicFolderPickerLoaded loaded when loaded.folders.isNotEmpty => _RescanBar(
            loaded: loaded,
          ),
          _ => null,
        },
        body: PageScrollbar(
          child: CustomScrollView(
            slivers: [
              const SliverToBoxAdapter(child: PageTopSpace()),
              const SliverToBoxAdapter(child: MusicAccessLostBanner()),
              if (picker case final MusicFolderPickerLoaded loaded) ...[
                // With Music off and no other folder, it says why the library is empty.
                if (loaded.folders.isNotEmpty || loaded.isMusicOff)
                  SliverToBoxAdapter(child: _SummaryCard(loaded: loaded)),
                SliverToBoxAdapter(child: MusicPlacesGroup(loaded: loaded)),
                if (loaded.folders.isNotEmpty)
                  SliverToBoxAdapter(
                    child: SectionHeader(
                      title: l10n.libraryScanFoldersHeader(loaded.folders.length),
                    ),
                  ),
              ],
              const MusicFolderChecklist(collapsedCount: collapsedFolderCount),
              Builder(
                builder: (context) => SliverToBoxAdapter(
                  child: SizedBox(height: MediaQuery.paddingOf(context).bottom + AppSpacing.xl),
                ),
              ),
            ],
          ),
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
              style: textTheme.displaySmall?.copyWith(
                fontSize: _bigNumberSize,
                // Design `.stg-big`: 700 44/1, −0.02 em, tabular figures.
                height: 1,
                letterSpacing: -0.88,
                fontFeatures: AppFonts.tabularFigures,
                color: onCard,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.libraryScanSummaryLabel(songCount),
              // Design `.stg-big-l`: Roboto Flex 600 14/20.
              style: textTheme.labelLarge?.copyWith(letterSpacing: 0, color: onCard),
            ),
            const SizedBox(height: 6),
            Text(
              loaded.isMusicOff
                  ? l10n.musicPlacesMusicOff
                  : skippedFolderCount == 0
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

/// The bar at the bottom, always there so a tick never moves or covers a row: the scan's
/// status and "Rescan library"; while ticks wait for a rescan, "109 songs after a rescan with
/// these folders." (or "Tick at least one folder.") and "Rescan with these folders".
class _RescanBar extends ConsumerWidget {
  const _RescanBar({required this.loaded});

  final MusicFolderPickerLoaded loaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isScanning = ref.watch(libraryScanProvider.select((s) => s is LibraryScanRunning));
    final hasChanges = loaded.hasUnsavedChanges;
    final hasTicks = loaded.tickedPaths.isNotEmpty;
    return PageBottomBar(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasChanges)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    hasTicks
                        ? l10n.libraryScanSongsAfterRescan(loaded.tickedSongCount)
                        : l10n.libraryScanNoFolderTicked,
                    style: context.appText.note.copyWith(color: colors.primary),
                  ),
                ),
              )
            else
              const LibraryScanStatusLine(),
            const SizedBox(height: AppSpacing.sm),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
              child: PillButton(
                label: hasChanges ? l10n.libraryScanRescanToApply : l10n.libraryScanRescan,
                icon: AppIcons.refresh,
                style: hasChanges ? PillButtonStyle.filled : PillButtonStyle.tonal,
                onPressed: isScanning || !hasTicks
                    ? null
                    : hasChanges
                    ? ref.read(musicFolderPickerProvider.notifier).saveAndScan
                    : ref.read(libraryScanProvider.notifier).scan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
