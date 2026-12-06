import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import 'selection_actions.dart';

/// Selection mode's action bar (design tonal-select.css `.sel-acts`): replaces the mini player
/// and the nav bar with Add to playlist, Delete and More (Play next, Add to end of queue, Edit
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
    return Semantics(
      container: true,
      label: l10n.selectionActionsLabel,
      explicitChildNodes: true,
      child: Material(
        color: colors.surfaceContainer,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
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
                  child: _ActionButton(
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
                  ),
                ),
              ],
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
          constraints: const BoxConstraints(minHeight: AppSizes.navBarHeight),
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

/// More: a menu with Play next, Add to end of queue and Edit tags. It flips above the bar
/// because there is no room below (design: "lift it above the action bar").
class _MoreButton extends StatelessWidget {
  const _MoreButton({
    required this.label,
    required this.onPlayNext,
    required this.onAddToEnd,
    required this.onEditTags,
  });

  final String label;
  final VoidCallback onPlayNext;
  final VoidCallback onAddToEnd;
  final VoidCallback onEditTags;

  // Same look as the song ⋮ menu (core/widgets/song_menu.dart).
  static const double _menuMinWidth = 196;
  static const double _menuIconSize = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    MenuItemButton item(IconData icon, String text, VoidCallback onPressed) => MenuItemButton(
      onPressed: onPressed,
      style: MenuItemButton.styleFrom(
        minimumSize: const Size(_menuMinWidth, AppSizes.minTouchTarget),
      ),
      leadingIcon: Icon(icon, size: _menuIconSize, color: colors.onSurfaceVariant),
      child: Text(text),
    );
    return MenuAnchor(
      style: MenuStyle(backgroundColor: WidgetStatePropertyAll(colors.surfaceContainerHigh)),
      menuChildren: [
        item(AppIcons.playlistPlay, l10n.libraryPlayNext, onPlayNext),
        item(AppIcons.queueMusic, l10n.libraryAddToEndOfQueue, onAddToEnd),
        item(AppIcons.edit, l10n.tagEditorMenuItem, onEditTags),
      ],
      builder: (context, controller, _) => _ActionButton(
        icon: AppIcons.moreVert,
        label: label,
        color: colors.onSurface,
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}
