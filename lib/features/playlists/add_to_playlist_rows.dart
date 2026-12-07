import 'package:flutter/material.dart';

import 'package:music_player/core/widgets/option_rows.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';

/// What a playlist row's round tick says: all the songs are in, some are, or none.
enum AddToPlaylistTick { none, some, all }

/// One row of an Add to playlist sheet:
/// the name over a muted line, and a round tick at the end ([tick] null: no tick, as on New
/// playlist). Screen readers hear a ticked row as a checked checkbox, and "some in" as mixed.
class AddToPlaylistRow extends StatelessWidget {
  const AddToPlaylistRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.tick,
    this.isIconPrimary = false,
  });

  final IconData icon;

  /// Favourites' heart is filled and in `primary`; other icons are muted.
  final bool isIconPrimary;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final AddToPlaylistTick? tick;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tick = this.tick;
    final isAllIn = tick == AddToPlaylistTick.all;
    return MergeSemantics(
      child: Semantics(
        checked: tick == null ? null : isAllIn,
        mixed: tick == AddToPlaylistTick.some ? true : null,
        child: OptionRow(
          tileChild: Icon(icon, fill: isIconPrimary ? 1 : 0),
          title: title,
          subtitle: subtitle,
          onTap: onTap,
          trailing: tick == null
              ? null
              : Icon(
                  isAllIn ? AppIcons.checkCircle : AppIcons.radioButtonUnchecked,
                  fill: isAllIn ? 1 : 0,
                  color: isAllIn ? colors.primary : colors.onSurfaceVariant,
                ),
        ),
      ),
    );
  }
}

/// The muted tip under the card, with an info icon (design `.why.pl-tip`: margin 12 24 4,
/// icon 18, gap 10, 13/18).
class AddToPlaylistTip extends StatelessWidget {
  const AddToPlaylistTip(this.text, {super.key});

  final String text;

  static const double _iconSize = 18;
  static const double _iconGap = 10;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Icon(AppIcons.info, size: _iconSize, color: muted),
          const SizedBox(width: _iconGap),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: muted)),
          ),
        ],
      ),
    );
  }
}
