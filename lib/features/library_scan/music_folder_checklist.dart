import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/widgets/action_rows.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/long_sliver_list.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/platform/models.dart';

import '../../core/widgets/double_tap_guard.dart';
import 'library_scan_view_model.dart';
import 'music_folder_label.dart';
import 'music_folder_picker_state.dart';
import 'music_folder_picker_view_model.dart';

/// The folder checklist as one sliver: a checkbox row per folder with its song count (spec §2
/// "Checkbox row"), plus the loading, empty, access-off and error states. With
/// [collapsedCount], only that many rows show until "Show all N folders" is tapped. With
/// [showsNotMusicHints] (onboarding), a folder that looks like audiobooks or ringtones says so.
class MusicFolderChecklist extends ConsumerStatefulWidget {
  const MusicFolderChecklist({super.key, this.collapsedCount, this.showsNotMusicHints = false});

  final int? collapsedCount;
  final bool showsNotMusicHints;

  @override
  ConsumerState<MusicFolderChecklist> createState() => _MusicFolderChecklistState();
}

class _MusicFolderChecklistState extends ConsumerState<MusicFolderChecklist> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(musicFolderPickerProvider);
    final picker = ref.read(musicFolderPickerProvider.notifier);
    Widget box(Widget child) => SliverToBoxAdapter(child: child);
    return switch (state) {
      MusicFolderPickerLoading() => box(
        const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      MusicFolderPickerAccessLost() => box(
        EmptyState(
          icon: AppIcons.folderOff,
          title: l10n.libraryScanAccessLostTitle,
          message: l10n.libraryScanAccessLostMessage,
          actions: [
            PillButton(
              label: l10n.libraryScanTurnBackOn,
              onPressed: () async {
                await ref.read(libraryScanProvider.notifier).turnAccessBackOn();
                await picker.load();
              },
            ),
          ],
        ),
      ),
      MusicFolderPickerFailed() => box(
        EmptyState(
          icon: AppIcons.errorIcon,
          title: l10n.libraryScanFoldersFailed,
          actions: [PillButton(label: l10n.libraryScanTryAgain, onPressed: _tryAgain)],
        ),
      ),
      final MusicFolderPickerLoaded loaded when loaded.folders.isEmpty => box(
        EmptyState(
          icon: AppIcons.libraryMusic,
          title: l10n.libraryScanNoFoldersTitle,
          message: loaded.removedDefaults.isEmpty
              ? l10n.libraryScanNoFoldersMessage
              : l10n.musicPlacesNoSongs,
          actions: [
            PillButton(
              label: l10n.libraryScanTryAgain,
              style: PillButtonStyle.tonal,
              onPressed: _tryAgain,
            ),
          ],
        ),
      ),
      final MusicFolderPickerLoaded loaded => _list(context, loaded, picker),
    };
  }

  /// Reads the folders again and says so: without music the page looks the same after it.
  Future<void> _tryAgain() async {
    final l10n = AppLocalizations.of(context);
    showAppSnackBar(context, message: l10n.topBarRescanStarted);
    await ref.read(musicFolderPickerProvider.notifier).load();
    if (!mounted) return;
    switch (ref.read(musicFolderPickerProvider)) {
      case MusicFolderPickerLoaded(folders: []):
        showAppSnackBar(context, message: l10n.libraryScanSongsFound(0));
      case MusicFolderPickerFailed():
        showAppSnackBar(context, message: l10n.libraryScanFoldersFailed);
      case _:
        // The folders, or that music access is off, show in the list.
        return;
    }
  }

  Widget _list(
    BuildContext context,
    MusicFolderPickerLoaded loaded,
    MusicFolderPickerViewModel picker,
  ) {
    final collapsedCount = widget.collapsedCount;
    final isCollapsed =
        !_isExpanded && collapsedCount != null && loaded.folders.length > collapsedCount;
    final shownCount = isCollapsed ? collapsedCount : loaded.folders.length;
    return LongSliverList.builder(
      itemCount: shownCount + (isCollapsed ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == shownCount) {
          return _ShowAllButton(
            folderCount: loaded.folders.length,
            onTap: () {
              DoubleTapGuard.ignoreSecondTap(context);
              setState(() => _isExpanded = true);
            },
          );
        }
        final folder = loaded.folders[index];
        return _FolderRow(
          folder: folder,
          isTicked: loaded.tickedPaths.contains(folder.path),
          notMusicKind: widget.showsNotMusicHints ? loaded.notMusicKinds[folder.path] : null,
          onToggle: () => picker.toggle(folder.path),
        );
      },
    );
  }
}

class _FolderRow extends StatelessWidget {
  const _FolderRow({
    required this.folder,
    required this.isTicked,
    required this.notMusicKind,
    required this.onToggle,
  });

  final MusicFolder folder;
  final bool isTicked;

  /// What the folder looks like instead of music ("ringtones"), shown after the song count.
  final String? notMusicKind;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = musicFolderLabel(folder.relativePath);
    final title = label.subFolders.isEmpty
        ? l10n.libraryScanFolderRoot(label.topFolder)
        : label.subFolders.join(l10n.libraryScanFolderSeparator);
    return _InList(
      child: Semantics(
        enabled: true,
        checked: isTicked,
        child: OptionRow(
          mark: ExcludeSemantics(
            child: Icon(
              isTicked ? AppIcons.checkBox : AppIcons.checkBoxOutlineBlank,
              fill: isTicked ? 1 : 0,
              color: isTicked ? context.colors.primary : context.colors.onSurfaceVariant,
            ),
          ),
          title: title,
          subtitleSpan: _subtitle(context),
          isChoice: true,
          onTap: onToggle,
        ),
      ),
    );
  }

  InlineSpan _subtitle(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final songs = isTicked
        ? l10n.libraryScanFolderSongs(folder.songCount)
        : l10n.libraryScanFolderSkipped(folder.songCount);
    final kind = notMusicKind;
    if (kind == null) return TextSpan(text: songs);
    final looksLike = l10n.onboardingFolderLooksLike(kind);
    final text = l10n.onboardingFolderRowHint(songs, looksLike);
    final start = text.indexOf(looksLike);
    return TextSpan(
      children: [
        TextSpan(text: text.substring(0, start)),
        TextSpan(
          text: looksLike,
          style: TextStyle(color: colors.primary, fontWeight: FontWeight.w600),
        ),
        TextSpan(text: text.substring(start + looksLike.length)),
      ],
    );
  }
}

/// "Show all N folders": an action on the list, so a small outlined button under it (design
/// 2026-12-21, form B), not a row of it.
class _ShowAllButton extends StatelessWidget {
  const _ShowAllButton({required this.folderCount, required this.onTap});

  final int folderCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListMoreButton(
    icon: AppIcons.expandMore,
    label: AppLocalizations.of(context).libraryScanShowAllFolders(folderCount),
    top: ActionRows.gapToCard,
    onPressed: onTap,
  );
}

/// The place of an [OptionList] row, for rows that stand alone in the page's own list.
class _InList extends StatelessWidget {
  const _InList({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: OptionList.side, vertical: 1),
    child: Material(type: MaterialType.transparency, child: child),
  );
}
