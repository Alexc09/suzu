import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';
import 'song_cover.dart';

/// An album in the 2-column grid (spec §2 "Album card"): square cover, title (2 lines), song count.
class AlbumCard extends StatelessWidget {
  const AlbumCard({
    super.key,
    required this.title,
    required this.songCount,
    required this.cover,
    this.onTap,
  });

  /// Null or empty shows "Unknown album".
  final String? title;
  final int songCount;
  final CoverArt cover;
  final VoidCallback? onTap;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(8, 8, 8, 12);
  static const EdgeInsets _titlePadding = EdgeInsets.fromLTRB(4, 10, 4, 2);
  static const int _titleMaxLines = 2;

  /// The height of a card [width] wide with room for two title lines, so a grid can give every
  /// card the same height with no empty band under the count (review R1-B17).
  static double heightFor(BuildContext context, double width) {
    final scaler = MediaQuery.textScalerOf(context);
    double lineHeight(TextStyle? style) {
      final fontSize = style?.fontSize ?? 14;
      return scaler.scale(fontSize) * (style?.height ?? 1);
    }

    final coverSize = width - _padding.horizontal;
    final titleHeight = lineHeight(context.appText.cardTitle) * _titleMaxLines;
    final countHeight = lineHeight(Theme.of(context).textTheme.bodySmall);
    return _padding.vertical + coverSize + _titlePadding.vertical + titleHeight + countHeight;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final albumTitle = (title == null || title!.trim().isEmpty) ? l10n.unknownAlbum : title!;
    return Material(
      color: colors.surfaceContainer,
      borderRadius: AppRadii.cardRadius,
      child: Pressable(
        onTap: onTap,
        borderRadius: AppRadii.cardRadius,
        child: Padding(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LayoutBuilder(
                builder: (context, constraints) =>
                    SongCover(art: cover, size: constraints.maxWidth, radius: AppRadii.cover),
              ),
              Padding(
                padding: _titlePadding,
                child: Text(
                  albumTitle,
                  maxLines: _titleMaxLines,
                  overflow: TextOverflow.ellipsis,
                  style: context.appText.cardTitle.copyWith(color: colors.onSurface),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  l10n.songCount(songCount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
