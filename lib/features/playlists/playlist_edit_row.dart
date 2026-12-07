import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/queries/library_song.dart';

/// A song row in Edit order (spec §2 "Song row (edit mode)", design `.pl-edit-row`): cover,
/// title over artist, ↑, ↓ and remove (20 dp icons, 6 apart, 8 from the end). The first row's ↑
/// and the last row's ↓ are disabled.
class PlaylistEditRow extends StatelessWidget {
  const PlaylistEditRow({
    super.key,
    required this.song,
    required this.isFirst,
    required this.isLast,
    required this.onUp,
    required this.onDown,
    required this.onRemove,
  });

  final LibrarySong song;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onUp;
  final VoidCallback onDown;
  final VoidCallback onRemove;

  static const double _coverGap = 14;
  static const double _buttonGap = 6;
  static const double _iconSize = 20;

  /// `.row-sub { margin-top: 1px }`.
  static const double _artistGap = 1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Semantics(
      customSemanticsActions: {
        if (!isFirst) CustomSemanticsAction(label: l10n.playlistsMoveUp(song.title)): onUp,
        if (!isLast) CustomSemanticsAction(label: l10n.playlistsMoveDown(song.title)): onDown,
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.listSide,
            AppSpacing.sm,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              SongCover(
                art: CoverArt(seedKey: '${song.id}', title: song.title),
                size: AppSizes.rowCover,
                radius: AppRadii.cover,
              ),
              const SizedBox(width: _coverGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: _artistGap),
                    Text(
                      shownArtist(song.artist, l10n.unknownArtist),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _buttonGap),
              IconButton(
                tooltip: l10n.playlistsMoveUp(song.title),
                onPressed: isFirst ? null : onUp,
                iconSize: _iconSize,
                color: colors.onSurfaceVariant,
                icon: const Icon(AppIcons.arrowUpward),
              ),
              const SizedBox(width: _buttonGap),
              IconButton(
                tooltip: l10n.playlistsMoveDown(song.title),
                onPressed: isLast ? null : onDown,
                iconSize: _iconSize,
                color: colors.onSurfaceVariant,
                icon: const Icon(AppIcons.arrowDownward),
              ),
              const SizedBox(width: _buttonGap),
              IconButton(
                tooltip: l10n.playlistsRemoveSong(song.title),
                onPressed: onRemove,
                iconSize: _iconSize,
                icon: Icon(AppIcons.removeCircleOutline, color: colors.error),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
