import 'package:flutter/material.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';

/// One item of a ⋮ menu (spec §2 "Menu": 48 high, icon 20 muted, 14 dp label).
class SongMenuItem {
  const SongMenuItem({
    required this.icon,
    required this.label,
    required this.onSelected,
  });
  final IconData icon;
  final String label;
  final VoidCallback onSelected;
}

/// Opens a menu right-aligned under the widget of [anchorContext] (the song
/// row), and runs the picked item's action.
Future<void> showSongMenu(
  BuildContext anchorContext,
  List<SongMenuItem> items,
) async {
  final box = anchorContext.findRenderObject()! as RenderBox;
  final overlay =
      Overlay.of(anchorContext).context.findRenderObject()! as RenderBox;
  final topRight = box.localToGlobal(
    Offset(box.size.width, box.size.height / 2),
    ancestor: overlay,
  );
  final colors = anchorContext.colors;
  final picked = await showMenu<SongMenuItem>(
    context: anchorContext,
    position: RelativeRect.fromLTRB(
      topRight.dx,
      topRight.dy,
      overlay.size.width - topRight.dx,
      0,
    ),
    color: colors.surfaceContainerHigh,
    constraints: const BoxConstraints(minWidth: _menuMinWidth),
    items: [
      for (final item in items)
        PopupMenuItem<SongMenuItem>(
          value: item,
          height: AppSizes.minTouchTarget,
          child: Row(
            children: [
              Icon(item.icon, size: 20, color: colors.onSurfaceVariant),
              const SizedBox(width: AppSpacing.md),
              Flexible(child: Text(item.label)),
            ],
          ),
        ),
    ],
  );
  picked?.onSelected();
}

const double _menuMinWidth = 196;
