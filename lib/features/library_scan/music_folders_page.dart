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
import 'music_folder_picker_state.dart';
import 'music_folder_picker_view_model.dart';

/// Settings › Music folders (spec §4.21): a summary card, Rescan, and the folder checklist.
/// "Places to look for music" and "Add a folder" need Android's folder picker, which the bridge
/// does not offer yet, so they are left out.
class MusicFoldersPage extends ConsumerWidget {
  const MusicFoldersPage({super.key});

  /// The design shows the first 8 folders, then "Show all N folders".
  static const int collapsedFolderCount = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final picker = ref.watch(musicFolderPickerProvider);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: AppSizes.topBarHeight,
        title: Text(
          l10n.libraryScanFoldersPageTitle,
          style: context.appText.pageBarTitle,
        ),
      ),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: MusicAccessLostBanner()),
          if (picker case final MusicFolderPickerLoaded loaded
              when loaded.folders.isNotEmpty) ...[
            SliverToBoxAdapter(child: _SummaryCard(loaded: loaded)),
            SliverToBoxAdapter(child: _RescanArea(loaded: loaded)),
            SliverToBoxAdapter(
              child: SectionHeader(
                title: l10n.libraryScanFoldersHeader(loaded.folders.length),
              ),
            ),
          ],
          const MusicFolderChecklist(collapsedCount: collapsedFolderCount),
          SliverToBoxAdapter(
            child: SizedBox(
              height: MediaQuery.paddingOf(context).bottom + AppSpacing.xl,
            ),
          ),
        ],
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
    final songCount = loaded.tickedSongCount;
    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.xs,
        AppSpacing.listSide,
        AppSpacing.lg,
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.textSide,
        vertical: 18,
      ),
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
                color: onCard,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.libraryScanSummaryLabel(songCount),
              style: textTheme.titleSmall?.copyWith(color: onCard),
            ),
            const SizedBox(height: 6),
            Text(
              loaded.skippedFolderCount == 0
                  ? l10n.libraryScanSummaryAll(loaded.folders.length)
                  : l10n.libraryScanSummarySkipped(
                      loaded.skippedFolderCount,
                      loaded.skippedSongCount,
                    ),
              style: context.appText.note.copyWith(color: onCard),
            ),
            if (loaded.skippedFolderCount > 0) ...[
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

class _RescanArea extends ConsumerWidget {
  const _RescanArea({required this.loaded});

  final MusicFolderPickerLoaded loaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isScanning = ref.watch(
      libraryScanProvider.select((s) => s is LibraryScanRunning),
    );
    final hasChanges = loaded.hasUnsavedChanges;
    final canRescan = !isScanning && loaded.tickedPaths.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (hasChanges)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.textSide,
                0,
                AppSpacing.textSide,
                AppSpacing.sm,
              ),
              child: Text(
                loaded.tickedPaths.isEmpty
                    ? l10n.libraryScanNoFolderTicked
                    : l10n.libraryScanUnsavedChanges,
                style: context.appText.note.copyWith(
                  color: context.colors.primary,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.listSide,
            ),
            child: PillButton(
              label: hasChanges
                  ? l10n.libraryScanRescanToApply
                  : l10n.libraryScanRescan,
              icon: AppIcons.refresh,
              style: hasChanges
                  ? PillButtonStyle.filled
                  : PillButtonStyle.tonal,
              onPressed: canRescan
                  ? () => hasChanges
                        ? ref
                              .read(musicFolderPickerProvider.notifier)
                              .saveAndScan()
                        : ref.read(libraryScanProvider.notifier).scan()
                  : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const LibraryScanStatusLine(showsIdle: false),
        ],
      ),
    );
  }
}
