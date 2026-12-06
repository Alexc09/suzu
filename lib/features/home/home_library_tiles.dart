import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/pressable.dart';

/// Home's "Your library" tiles (design `.tiles`): Shuffle all, Favourites and Folders, three
/// equal tiles in one row.
class HomeLibraryTiles extends StatelessWidget {
  const HomeLibraryTiles({
    super.key,
    required this.songCount,
    required this.folderCount,
    required this.onShuffleAll,
    required this.onOpenFavourites,
    required this.onOpenFolders,
  });

  final int songCount;
  final int folderCount;
  final VoidCallback onShuffleAll;
  final VoidCallback onOpenFavourites;
  final VoidCallback onOpenFolders;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _Tile(
                icon: AppIcons.shuffle,
                title: l10n.homeTileShuffleAll,
                subtitle: l10n.songCount(songCount),
                onTap: onShuffleAll,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Tile(
                icon: AppIcons.favorite,
                isIconFilled: true,
                title: l10n.homeFavourites,
                subtitle: l10n.homeTileFavouritesHint,
                onTap: onOpenFavourites,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _Tile(
                icon: AppIcons.folder,
                title: l10n.homeTileFolders,
                subtitle: l10n.homeTileFolderCount(folderCount),
                onTap: onOpenFolders,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isIconFilled = false,
  });

  final IconData icon;
  final bool isIconFilled;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  /// `.tile`: at least 96 high, padding 14 12, 10 between the icon and the text.
  static const double _minHeight = 96;
  static const EdgeInsets _padding = EdgeInsets.symmetric(vertical: 14, horizontal: 12);
  static const double _gap = 10;

  /// `.tile b`: Figtree 650 14/18.
  static const double _titleLineHeight = 18;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final titleStyle = context.appText.cardTitle.copyWith(
      fontWeight: AppFontWeights.semiBoldPlus,
      height: _titleLineHeight / context.appText.cardTitle.fontSize!,
      color: colors.onSurface,
    );
    return Material(
      color: colors.surfaceContainer,
      borderRadius: AppRadii.cardRadius,
      child: Pressable(
        onTap: onTap,
        borderRadius: AppRadii.cardRadius,
        semanticLabel: '$title, $subtitle',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: _padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, fill: isIconFilled ? 1 : 0, color: colors.primary),
                const SizedBox(height: _gap),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: titleStyle),
                    Text(
                      subtitle,
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
