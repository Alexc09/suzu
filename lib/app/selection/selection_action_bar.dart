import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/selection/song_selection.dart';
import '../../features/playlists/remove_from_playlist.dart';
import 'selection_actions.dart';

/// Selection mode's action bar (design tonal-select.css `.sel-acts`): the same strip of glass as
/// the bottom bar. It replaces the mini player and the bottom bar with Add to playlist, Delete and More (Play next, Add to end of queue, Edit
/// tags; the menu opens above the bar).
class SelectionActionBar extends ConsumerWidget {
  const SelectionActionBar({super.key, required this.shellContext, required this.tabNavigator});

  /// The shell's context, for the Add to playlist sheet and the delete's Undo. It outlives this
  /// bar, which goes away once selection mode ends, maybe before the delete is done.
  final BuildContext shellContext;

  /// The current tab's navigator, for Edit tags.
  final NavigatorState? Function() tabNavigator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final actions = ref.read(selectionActionsProvider);
    // On a playlist page the second button takes songs out of the playlist, and Delete from
    // phone moves into More, so the easy tap never deletes files (review R1-D05).
    final isPlaylist = ref.watch(
      songSelectionProvider.select((state) => playlistIdOfListKey(state.listKey) != null),
    );
    // ⋮ › Select songs starts with nothing ticked.
    final hasTicked = ref.watch(songSelectionProvider.select((s) => s.selectedIds.isNotEmpty));
    return Semantics(
      container: true,
      label: l10n.selectionActionsLabel,
      explicitChildNodes: true,
      child: GlassPane(
        kind: GlassKind.bottomBar,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
          child: _DimmedWhen(
            isDimmed: !hasTicked,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _ActionButton(
                      icon: AppIcons.playlistAdd,
                      label: l10n.selectionAddToPlaylist,
                      color: colors.onSurface,
                      onTap: () => actions.addToPlaylist(shellContext),
                    ),
                  ),
                  Expanded(
                    child: isPlaylist
                        ? _ActionButton(
                            icon: AppIcons.removeCircleOutline,
                            label: l10n.selectionRemove,
                            color: colors.onSurface,
                            onTap: () => actions.removeFromPlaylist(shellContext),
                          )
                        : _ActionButton(
                            icon: AppIcons.delete,
                            label: l10n.selectionDelete,
                            color: colors.error,
                            onTap: () => actions.delete(shellContext),
                          ),
                  ),
                  Expanded(
                    child: _MoreButton(
                      label: l10n.selectionMore,
                      onPlayNext: () => actions.queue(isPlayNext: true),
                      onAddToEnd: () => actions.queue(isPlayNext: false),
                      onEditTags: () => actions.editTags(tabNavigator()),
                      onDeleteFromPhone: isPlaylist ? () => actions.delete(shellContext) : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One of the bar's three buttons: an icon in a 64 × 32 pill over a 12 / 16 label.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  static const double _pillWidth = 64;
  static const double _pillHeight = 32;
  static const double _labelGap = 4;
  // Design `.sel-lb`: 600 12 / 16, +0.01 em.
  static const double _labelLetterSpacing = 0.12;

  @override
  Widget build(BuildContext context) {
    final labelStyle = Theme.of(context).textTheme.labelMedium!.copyWith(
      color: color,
      fontWeight: FontWeight.w600,
      letterSpacing: _labelLetterSpacing,
    );
    return Semantics(
      container: true,
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.selectionBarHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: _pillWidth,
                  height: _pillHeight,
                  child: Icon(icon, color: color),
                ),
                const SizedBox(height: _labelGap),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, maxLines: 1, style: labelStyle),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// More: a menu with Play next, Add to end of queue and Edit tags (and Delete from phone on a
/// playlist page). It opens above the bar, where there is room.
class _MoreButton extends StatelessWidget {
  const _MoreButton({
    required this.label,
    required this.onPlayNext,
    required this.onAddToEnd,
    required this.onEditTags,
    this.onDeleteFromPhone,
  });

  final String label;
  final VoidCallback onPlayNext;
  final VoidCallback onAddToEnd;
  final VoidCallback onEditTags;
  final VoidCallback? onDeleteFromPhone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final deleteFromPhone = onDeleteFromPhone;
    return _ActionButton(
      icon: AppIcons.moreVert,
      label: label,
      color: context.colors.onSurface,
      onTap: () => showAppMenu(context, [
        AppMenuItem(
          icon: AppIcons.playlistPlay,
          label: l10n.libraryPlayNext,
          onSelected: onPlayNext,
        ),
        AppMenuItem(
          icon: AppIcons.queueMusic,
          label: l10n.libraryAddToEndOfQueue,
          onSelected: onAddToEnd,
        ),
        AppMenuItem(icon: AppIcons.edit, label: l10n.tagEditorMenuItem, onSelected: onEditTags),
        if (deleteFromPhone != null)
          AppMenuItem(
            icon: AppIcons.delete,
            label: l10n.deleteFromPhone,
            onSelected: deleteFromPhone,
          ),
      ]),
    );
  }
}

/// The actions look and are off while no song is ticked.
class _DimmedWhen extends StatelessWidget {
  const _DimmedWhen({required this.isDimmed, required this.child});

  final bool isDimmed;
  final Widget child;

  static const double _opacity = 0.5;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: isDimmed,
    child: ExcludeSemantics(
      excluding: isDimmed,
      child: Opacity(opacity: isDimmed ? _opacity : 1, child: child),
    ),
  );
}
