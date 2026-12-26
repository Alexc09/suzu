import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/pressable.dart';

/// Home's "Your library" tiles (design `.tiles`): Shuffle all, Favourites, Folders and Chord
/// progressions, two by two; under each other where large text would break a word.
class HomeLibraryTiles extends StatelessWidget {
  const HomeLibraryTiles({
    super.key,
    required this.songCount,
    required this.folderCount,
    required this.progressionCount,
    required this.onShuffleAll,
    required this.onOpenFavourites,
    required this.onOpenFolders,
    required this.onOpenProgressions,
  });

  final int songCount;
  final int folderCount;

  /// Null while nobody knows it: the tile then keeps the line free.
  final int? progressionCount;
  final VoidCallback onShuffleAll;
  final VoidCallback onOpenFavourites;
  final VoidCallback onOpenFolders;
  final VoidCallback onOpenProgressions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final progressionCount = this.progressionCount;
    final tiles = [
      _Tile(
        icon: AppIcons.shuffle,
        title: l10n.homeTileShuffleAll,
        subtitle: l10n.songCount(songCount),
        onTap: onShuffleAll,
      ),
      _Tile(
        icon: AppIcons.favorite,
        isIconFilled: true,
        title: l10n.homeFavourites,
        subtitle: l10n.homeTileFavouritesHint,
        onTap: onOpenFavourites,
      ),
      _Tile(
        icon: AppIcons.folder,
        title: l10n.homeTileFolders,
        subtitle: l10n.homeTileFolderCount(folderCount),
        onTap: onOpenFolders,
      ),
      _Tile(
        icon: AppIcons.repeat,
        title: l10n.progressionsPageTitle,
        subtitle: progressionCount == null ? '' : l10n.homeTileProgressionCount(progressionCount),
        onTap: onOpenProgressions,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final half = (constraints.maxWidth - AppSpacing.sm) / 2;
          final perRow = tiles.every((tile) => tile.hasRoomForWords(context, half)) ? 2 : 1;
          return Column(
            spacing: AppSpacing.sm,
            children: [
              for (final row in tiles.slices(perRow))
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.sm,
                    children: [for (final tile in row) Expanded(child: tile)],
                  ),
                ),
            ],
          );
        },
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

  static TextStyle _titleStyle(BuildContext context) => context.appText.cardTitle.copyWith(
    fontWeight: AppFontWeights.semiBoldPlus,
    height: _titleLineHeight / context.appText.cardTitle.fontSize!,
    color: context.colors.onSurface,
  );

  /// Whether no word of the title breaks in a tile of this width.
  bool hasRoomForWords(BuildContext context, double width) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: _titleStyle(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final longestWord = painter.minIntrinsicWidth;
    painter.dispose();
    return longestWord <= width - _padding.horizontal;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.surfaceContainer,
      borderRadius: AppRadii.cardRadius,
      child: Pressable(
        onTap: onTap,
        borderRadius: AppRadii.cardRadius,
        isButton: true,
        semanticLabel: subtitle.isEmpty ? title : '$title, $subtitle',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          // The label has the words already.
          child: ExcludeSemantics(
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
                      Text(title, style: _titleStyle(context)),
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
      ),
    );
  }
}
