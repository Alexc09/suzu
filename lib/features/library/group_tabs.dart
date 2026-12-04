import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/album_card.dart';
import 'package:music_player/core/widgets/pressable.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/platform/artwork_cache.dart';

import 'library_groups.dart';
import 'library_providers.dart';
import 'library_song_row.dart';
import 'song_list_page.dart';

const double _gridGap = 12;
const int _albumColumns = 2;

/// Library › Albums: a 2-column grid of album cards (spec §4.4).
class AlbumsTabSliver extends StatelessWidget {
  const AlbumsTabSliver({super.key, required this.albums});

  final List<SongGroup> albums;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.listSide,
        vertical: AppSpacing.sm,
      ),
      sliver: SliverGrid.builder(
        gridDelegate: _AlbumGridDelegate(
          textRoom:
              MediaQuery.textScalerOf(context).scale(_albumTextLinesHeight) +
              _albumCardPadding,
        ),
        itemCount: albums.length,
        itemBuilder: (context, index) => _AlbumTile(album: albums[index]),
      ),
    );
  }
}

/// Room under the square cover for 2 title lines and the count, before text scaling.
const double _albumTextLinesHeight = 60;
const double _albumCardPadding = 34;

/// Square covers plus a text area that grows with the text size.
class _AlbumGridDelegate extends SliverGridDelegate {
  const _AlbumGridDelegate({required this.textRoom});

  final double textRoom;

  @override
  SliverGridLayout getLayout(SliverConstraints constraints) {
    final tileWidth =
        (constraints.crossAxisExtent - _gridGap * (_albumColumns - 1)) /
        _albumColumns;
    return SliverGridRegularTileLayout(
      crossAxisCount: _albumColumns,
      mainAxisStride: tileWidth + textRoom + _gridGap,
      crossAxisStride: tileWidth + _gridGap,
      childMainAxisExtent: tileWidth + textRoom,
      childCrossAxisExtent: tileWidth,
      reverseCrossAxis: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(_AlbumGridDelegate oldDelegate) =>
      oldDelegate.textRoom != textRoom;
}

class _AlbumTile extends ConsumerWidget {
  const _AlbumTile({required this.album});

  final SongGroup album;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final firstSong = ref
        .watch(librarySongsByIdProvider)
        .value?[album.songIds.first];
    final artwork = firstSong == null
        ? null
        : ref
              .watch(
                artworkProvider((
                  mediaStoreId: firstSong.mediaStoreId,
                  sizePx: libraryRowArtworkPx,
                )),
              )
              .value;
    final title = album.isUnknown ? l10n.unknownAlbum : album.name;
    return AlbumCard(
      title: title,
      songCount: album.songCount,
      cover: CoverArt(
        seedKey: 'album:$title',
        title: title,
        artworkBytes: artwork,
      ),
      onTap: () => pushSongList(
        context,
        kind: SongListKind.album,
        title: title,
        songIds: album.songIds,
      ),
    );
  }
}

/// Library › Artists: round letter tile, name, "12 songs", chevron.
class ArtistsTabSliver extends StatelessWidget {
  const ArtistsTabSliver({super.key, required this.artists});

  final List<SongGroup> artists;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SliverList.builder(
      itemCount: artists.length,
      itemBuilder: (context, index) {
        final artist = artists[index];
        final name = artist.isUnknown ? l10n.unknownArtist : artist.name;
        return GroupRow(
          icon: null,
          letter: coverInitial(name),
          isRound: true,
          title: name,
          isMuted: artist.isUnknown,
          subtitle: l10n.songCount(artist.songCount),
          onTap: () => pushSongList(
            context,
            kind: SongListKind.artist,
            title: name,
            songIds: artist.songIds,
          ),
        );
      },
    );
  }
}

/// Library › Folders: "75 folders · 646 songs", then one row per folder.
class FoldersTabSliver extends StatelessWidget {
  const FoldersTabSliver({
    super.key,
    required this.folders,
    required this.songCount,
  });

  final List<SongGroup> folders;
  final int songCount;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.md,
              AppSpacing.textSide,
              AppSpacing.sm,
            ),
            child: Text(
              l10n.libraryFolderSummary(folders.length, songCount),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: folders.length,
          itemBuilder: (context, index) {
            final folder = folders[index];
            final name = folder.name.isEmpty
                ? l10n.libraryMusicRoot
                : folder.name;
            return GroupRow(
              icon: AppIcons.folder,
              title: name,
              subtitle: l10n.songCount(folder.songCount),
              onTap: () => pushSongList(
                context,
                kind: SongListKind.folder,
                title: name,
                songIds: folder.songIds,
              ),
            );
          },
        ),
      ],
    );
  }
}

/// A row with a 52 dp icon tile (spec §2 "Icon tile"), a title, a muted
/// subtitle and a chevron. Shared by artists and folders.
class GroupRow extends StatelessWidget {
  const GroupRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.letter,
    this.isRound = false,
    this.isMuted = false,
  });

  final IconData? icon;

  /// Shown in the tile instead of [icon] (artists).
  final String? letter;
  final bool isRound;
  final String title;
  final String subtitle;
  final bool isMuted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    return Pressable(
      onTap: onTap,
      pressedScale: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.listSide,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            children: [
              Container(
                width: AppSizes.rowCover,
                height: AppSizes.rowCover,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.secondaryContainer,
                  shape: isRound ? BoxShape.circle : BoxShape.rectangle,
                  borderRadius: isRound
                      ? null
                      : BorderRadius.circular(AppRadii.cover),
                ),
                child: letter != null
                    ? ExcludeSemantics(
                        child: Text(
                          letter!,
                          style: text.cardTitle.copyWith(
                            color: colors.onSecondaryContainer,
                          ),
                        ),
                      )
                    : Icon(icon, color: colors.onSecondaryContainer),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.rowTitle.copyWith(
                        color: isMuted
                            ? colors.onSurfaceVariant
                            : colors.onSurface,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: text.rowSubtitle.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
