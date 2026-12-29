import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/album_card.dart';
import 'package:music_player/core/widgets/long_sliver_list.dart';
import 'package:music_player/core/widgets/pressable.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/whole_words.dart';
import 'package:music_player/platform/artwork_cache.dart';

import 'library_groups.dart';
import 'library_providers.dart';
import 'library_song_row.dart';
import 'song_list_page.dart';

const double _gridGap = 12;
const int _albumColumns = 2;

/// Space between a group row's text and its chevron, as between the tile and the text.
const double _rowGap = 14;

/// Gap above a group row's subtitle.
const double _subtitleTop = 1;

/// The Artists tile letter for "Unknown artist" (design tonal-app.js: "?").
const String _unknownArtistLetter = '?';

/// Library › Albums: a 2-column grid of album cards (spec §4.4). Each row is as tall as its
/// tallest card, so two one-line titles leave no empty band under the counts (review R1-B17).
class AlbumsTabSliver extends StatelessWidget {
  const AlbumsTabSliver({super.key, required this.albums});

  final List<SongGroup> albums;

  @override
  Widget build(BuildContext context) {
    final rowCount = (albums.length / _albumColumns).ceil();
    return SliverPadding(
      // The tab panel's 8 dp plus the grid's own 4 dp above; 4 dp under the last row.
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        AppSpacing.md,
        AppSpacing.listSide,
        AppSpacing.xs,
      ),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final tileWidth =
              (constraints.crossAxisExtent - _gridGap * (_albumColumns - 1)) / _albumColumns;
          return LongSliverList.builder(
            itemCount: rowCount,
            itemBuilder: (context, row) => _albumRow(context, row, rowCount, tileWidth),
          );
        },
      ),
    );
  }

  Widget _albumRow(BuildContext context, int row, int rowCount, double tileWidth) {
    final l10n = AppLocalizations.of(context);
    final rowAlbums = albums.skip(row * _albumColumns).take(_albumColumns).toList();
    var height = 0.0;
    for (final album in rowAlbums) {
      final cardHeight = AlbumCard.heightFor(
        context,
        tileWidth,
        title: _albumTitle(l10n, album),
        songCount: album.songCount,
      );
      if (cardHeight > height) height = cardHeight;
    }
    return Padding(
      padding: EdgeInsets.only(bottom: row < rowCount - 1 ? _gridGap : 0),
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var column = 0; column < _albumColumns; column++) ...[
              if (column > 0) const SizedBox(width: _gridGap),
              Expanded(
                child: column < rowAlbums.length
                    ? _AlbumTile(album: rowAlbums[column])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _albumTitle(AppLocalizations l10n, SongGroup album) =>
    album.isUnknown ? l10n.unknownAlbum : album.name;

class _AlbumTile extends ConsumerWidget {
  const _AlbumTile({required this.album});

  final SongGroup album;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final firstSong = ref.watch(librarySongsByIdProvider).value?[album.songIds.first];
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
    final title = _albumTitle(l10n, album);
    return AlbumCard(
      title: title,
      songCount: album.songCount,
      cover: CoverArt(seedKey: 'album:$title', title: title, artworkBytes: artwork),
      onTap: () => pushSongList(context, kind: SongListKind.album, title: title, group: album),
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
    // The tab panel's 8 dp above the first row.
    return SliverPadding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      sliver: LongSliverList.builder(
        itemCount: artists.length,
        itemBuilder: (context, index) {
          final artist = artists[index];
          final name = artist.isUnknown ? l10n.unknownArtist : artist.name;
          return GroupRow(
            icon: null,
            letter: artist.isUnknown ? _unknownArtistLetter : coverInitial(name),
            isRound: true,
            title: name,
            isMuted: artist.isUnknown,
            isTitleOurs: artist.isUnknown,
            subtitle: l10n.songCount(artist.songCount),
            onTap: () =>
                pushSongList(context, kind: SongListKind.artist, title: name, group: artist),
          );
        },
      ),
    );
  }
}

/// Library › Folders: "75 folders · 646 songs", then one row per folder.
class FoldersTabSliver extends StatelessWidget {
  const FoldersTabSliver({super.key, required this.folders, required this.songCount});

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
              style: context.appText.rowSubtitle.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
        ),
        LongSliverList.builder(
          itemCount: folders.length,
          itemBuilder: (context, index) {
            final folder = folders[index];
            final name = folder.name.isEmpty ? l10n.libraryMusicRoot : folder.name;
            return GroupRow(
              icon: AppIcons.folder,
              title: name,
              isTitleOurs: folder.name.isEmpty,
              subtitle: l10n.songCount(folder.songCount),
              onTap: () =>
                  pushSongList(context, kind: SongListKind.folder, title: name, group: folder),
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
    this.isTitleOurs = false,
  });

  final IconData? icon;

  /// Shown in the tile instead of [icon] (artists).
  final String? letter;
  final bool isRound;
  final String title;
  final String subtitle;
  final bool isMuted;

  /// [title] is the app's own words, not a name.
  final bool isTitleOurs;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = context.appText;
    return Pressable(
      isButton: true,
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
                  borderRadius: isRound ? null : BorderRadius.circular(AppRadii.cover),
                ),
                child: letter != null
                    ? ExcludeSemantics(
                        child: Text(
                          letter!,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: colors.onSecondaryContainer,
                            height: 1,
                          ),
                        ),
                      )
                    : Icon(icon, color: colors.onSecondaryContainer),
              ),
              const SizedBox(width: _rowGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WholeWords(
                      // Off for a name.
                      isOn: isTitleOurs,
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.rowTitle.copyWith(
                          color: isMuted ? colors.onSurfaceVariant : colors.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: _subtitleTop),
                    Text(
                      subtitle,
                      style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _rowGap),
              Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
