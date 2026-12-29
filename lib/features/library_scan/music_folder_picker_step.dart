import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/list_scrollbar.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/save_or_tell.dart';

import 'music_folder_checklist.dart';
import 'music_folder_picker_state.dart';
import 'music_folder_picker_view_model.dart';
import 'music_folders_page.dart';
import 'music_places_groups.dart';

/// Onboarding's "Pick music folders" step body (design item 17): [header], a summary card, a note
/// about folders that look like audiobooks or ringtones, the checklist, and a button that saves
/// the ticked folders, starts the first scan and calls [onSaved].
class MusicFolderPickerStep extends ConsumerWidget {
  const MusicFolderPickerStep({
    super.key,
    required this.header,
    required this.continueLabel,
    required this.onSaved,
  });

  final Widget header;
  final String continueLabel;
  final VoidCallback onSaved;

  /// The onboarding footer button is 52 high (prototype `.ob-foot .pill-btn`).
  static const double _buttonMinHeight = 52;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(musicFolderPickerProvider);
    final isNothingTicked =
        state is MusicFolderPickerLoaded && state.folders.isNotEmpty && state.tickedPaths.isEmpty;
    final canContinue = state is MusicFolderPickerLoaded && !isNothingTicked;
    return Column(
      children: [
        Expanded(
          child: ListScrollbar(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(child: header),
                if (state case final MusicFolderPickerLoaded loaded
                    when loaded.folders.isNotEmpty) ...[
                  SliverToBoxAdapter(child: _FolderSummary(loaded: loaded)),
                  SliverToBoxAdapter(child: _NotMusicNote(loaded: loaded)),
                  SliverToBoxAdapter(child: _GroupLabel(folderCount: loaded.folders.length)),
                ],
                const MusicFolderChecklist(
                  collapsedCount: MusicFoldersPage.collapsedFolderCount,
                  showsNotMusicHints: true,
                ),
                if (state case final MusicFolderPickerLoaded loaded)
                  SliverToBoxAdapter(child: OtherPlacesGroup(loaded: loaded)),
                const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.lg)),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            AppSpacing.md,
            AppSpacing.listSide,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isNothingTicked)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Text(
                    AppLocalizations.of(context).libraryScanNoFolderTicked,
                    textAlign: TextAlign.center,
                    style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
                  ),
                ),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _buttonMinHeight),
                child: PillButton(
                  label: continueLabel,
                  onPressed: canContinue
                      ? () async {
                          final isSaved = await saveOrTell(context, () async {
                            await ref.read(musicFolderPickerProvider.notifier).saveAndScan();
                            return true;
                          });
                          if (isSaved != null) onSaved();
                        }
                      : null,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "646 songs in 75 folders", and how many folders are skipped (prototype `.ob-sum`).
class _FolderSummary extends StatelessWidget {
  const _FolderSummary({required this.loaded});

  final MusicFolderPickerLoaded loaded;

  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: 18, vertical: 14);
  static const double _iconGap = 14;
  static const double _skippedOpacity = 0.9;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final onCard = colors.onSecondaryContainer;
    final textTheme = Theme.of(context).textTheme;
    final songs = l10n.libraryScanFolderSongs(loaded.tickedSongCount);
    final summary = l10n.onboardingFoldersSummary(
      songs,
      l10n.onboardingFolderCount(loaded.tickedFolderCount),
    );
    final songsStart = summary.indexOf(songs);
    final skippedCount = loaded.skippedFolderCount;
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.md),
      padding: _padding,
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: MergeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(AppIcons.libraryMusic, color: onCard),
            const SizedBox(width: _iconGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: summary.substring(0, songsStart)),
                        TextSpan(
                          text: songs,
                          style: context.appText.emptyStateTitle.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(text: summary.substring(songsStart + songs.length)),
                      ],
                    ),
                    style: textTheme.bodyLarge?.copyWith(
                      color: onCard,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  Opacity(
                    opacity: _skippedOpacity,
                    child: Text(
                      skippedCount == 0
                          ? l10n.onboardingFoldersSummaryAllTicked
                          : l10n.onboardingFoldersSummarySkipped(skippedCount),
                      style: context.appText.note.copyWith(color: onCard),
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

/// How many folders looked like audiobooks or ringtones and start unticked (prototype `.ob-note`).
class _NotMusicNote extends StatelessWidget {
  const _NotMusicNote({required this.loaded});

  final MusicFolderPickerLoaded loaded;

  static const double _iconSize = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final count = loaded.notMusicKinds.length;
    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: AppRadii.cardRadius),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            count > 0 ? AppIcons.info : AppIcons.checkCircle,
            size: _iconSize,
            color: colors.primary,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              count > 0
                  ? l10n.onboardingFoldersLookLikeNotMusic(count)
                  : l10n.onboardingFoldersNoneLookLikeNotMusic,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Folders · 75" above the checklist (prototype `.sgroup-h`).
class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.folderCount});

  final int folderCount;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      AppSpacing.md,
      AppSpacing.textSide,
      AppSpacing.sm,
    ),
    child: Semantics(
      header: true,
      child: Text(
        AppLocalizations.of(context).libraryScanFoldersHeader(folderCount),
        style: context.appText.groupLabel.copyWith(color: context.colors.primary),
      ),
    ),
  );
}
