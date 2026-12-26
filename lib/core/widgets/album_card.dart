import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';
import 'song_cover.dart';
import 'whole_words.dart';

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
  static const EdgeInsets _countPadding = EdgeInsets.symmetric(horizontal: 4);
  static const int _titleMaxLines = 2;

  /// The height of a card [width] wide for [title] (1 or 2 lines) and [songCount], measured
  /// with the card's own text styles, so a grid row can be exactly as tall as its tallest card
  /// with no empty band under the count (review R1-B17). A null or empty [title] is measured as
  /// "Unknown album".
  static double heightFor(
    BuildContext context,
    double width, {
    required String? title,
    required int songCount,
  }) {
    final l10n = AppLocalizations.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    double textHeight(String text, TextStyle? style, int maxLines, double maxWidth) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        maxLines: maxLines,
        ellipsis: '…',
        textScaler: textScaler,
        textDirection: textDirection,
      )..layout(maxWidth: maxWidth);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final innerWidth = width - _padding.horizontal;
    final albumTitle = (title == null || title.trim().isEmpty) ? l10n.unknownAlbum : title;
    final titleHeight = textHeight(
      albumTitle,
      context.appText.cardTitle,
      _titleMaxLines,
      innerWidth - _titlePadding.horizontal,
    );
    final countHeight = textHeight(
      l10n.songCount(songCount),
      Theme.of(context).textTheme.bodySmall,
      1,
      innerWidth - _countPadding.horizontal,
    );
    final height =
        _padding.vertical + innerWidth + _titlePadding.vertical + titleHeight + countHeight;
    return height.ceilToDouble();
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
        isButton: true,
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
                padding: _countPadding,
                child: WholeWords.oneLine(
                  child: Text(
                    l10n.songCount(songCount),
                    maxLines: 1,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
