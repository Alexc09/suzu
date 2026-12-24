import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/format/artist_name.dart';
import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/song_file/song_file_menu.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/app_menu.dart';
import '../../data/logic/fuzzy_search.dart';
import '../../data/logic/search.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/providers.dart';
import 'search_actions.dart';
import 'search_block_words.dart';
import 'search_engine.dart';
import 'search_result_parts.dart';
import 'search_song_menu.dart';
import 'search_view_model.dart';
import 'search_widgets.dart';

/// Cover size in pixels for a 52 dp row cover at up to 3× density.
const int _rowArtworkPx = 160;

/// The song that plays now and whether it is playing (not paused).
final searchNowPlayingProvider = StreamProvider<({int? songId, bool isPlaying})>((ref) async* {
  final player = ref.watch(playerServiceProvider);
  final initial = player.state;
  yield (songId: initial.currentSongId, isPlaying: initial.isPlaying);
  yield* player.states.map((s) => (songId: s.currentSongId, isPlaying: s.isPlaying));
});

/// A row cover: the song's own art when it has one, else the made-up cover.
class _SongArt extends ConsumerWidget {
  const _SongArt({required this.seedKey, required this.title, required this.mediaStoreIds});

  final String seedKey;
  final String title;

  /// Songs to take the art from, in order: the first that has art wins (an album's first
  /// songs). Stops at one still loading.
  final List<int> mediaStoreIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Uint8List? artwork;
    for (final id in mediaStoreIds) {
      final value = ref.watch(artworkProvider((mediaStoreId: id, sizePx: _rowArtworkPx)));
      if (value.isLoading) break;
      if (value.value != null) {
        artwork = value.value;
        break;
      }
    }
    return SongCover(
      art: CoverArt(seedKey: seedKey, title: title, artworkBytes: artwork),
      size: AppSizes.rowCover,
      radius: AppRadii.cover,
    );
  }
}

/// One result row (design tonal-search.js): songs, lyric lines, artists, albums and the
/// Playlists group.
class SearchResultTile extends ConsumerWidget {
  const SearchResultTile({
    super.key,
    required this.provider,
    required this.hit,
    required this.pageContext,
    required this.onMenuOpening,
  });

  final NotifierProvider<SearchViewModel, SearchState> provider;
  final FuzzyHit hit;

  /// The Search page's context: the song menu's items open pages and sheets from it, so they
  /// work even when this row leaves the list (a deleted song).
  final BuildContext pageContext;

  /// Called before a song's menu opens (the field lets go of focus, review R2-F02).
  final VoidCallback onMenuOpening;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final actions = ref.watch(searchActionsProvider);
    final viewModel = ref.read(provider.notifier);
    final songsById = ref.watch(provider.select((s) => s.songsById));
    final doc = hit.doc;
    final nameRanges = matchRanges(hit, 0);
    VoidCallback? open(void Function()? action) => action == null
        ? null
        : () {
            viewModel.rememberQuery();
            action();
          };

    switch (doc.kind) {
      case SearchKind.song:
        return _songRow(context, ref, songsById[int.parse(doc.key)]!);
      case SearchKind.lyric:
        final song = songsById[doc.songId!]!;
        final startMs = doc.startMs;
        final lineAt = placeholderOffset(l10n.searchLyricLine);
        return SearchResultRow(
          leading: _SongArt(
            seedKey: '${song.id}',
            title: song.title,
            mediaStoreIds: [?song.mediaStoreId],
          ),
          title: l10n.searchLyricLine(doc.mainText),
          titleRanges: shiftRanges(nameRanges, lineAt),
          isTitleItalic: true,
          subtitle: startMs == null
              ? song.title
              : l10n.searchLyricSongAndTime(
                  song.title,
                  formatSongDuration(Duration(milliseconds: startMs)),
                ),
          trailingIcon: AppIcons.playArrow,
          onTap: () => viewModel.playLyricResult(hit),
        );
      case SearchKind.artist:
        final openArtist = actions.onOpenArtist;
        return SearchResultRow(
          leading: SearchTile(letter: coverInitial(doc.mainText), isRound: true),
          title: doc.mainText,
          titleRanges: nameRanges,
          subtitle: l10n.searchArtistRow(doc.count),
          trailingIcon: AppIcons.chevronRight,
          onTap: open(openArtist == null ? null : () => openArtist(context, doc.key)),
        );
      case SearchKind.album:
        final openAlbum = actions.onOpenAlbum;
        final albumId = albumIdOfKey(doc.key);
        return SearchResultRow(
          leading: _SongArt(
            seedKey: doc.mainText,
            title: doc.mainText,
            mediaStoreIds: viewModel.albumCoverIds(doc.mainText),
          ),
          title: doc.mainText,
          titleRanges: nameRanges,
          subtitle: l10n.searchAlbumRow(doc.count),
          trailingIcon: AppIcons.chevronRight,
          onTap: open(openAlbum == null ? null : () => openAlbum(context, albumId, doc.mainText)),
        );
      case SearchKind.playlist:
        return _listRow(context, actions, nameRanges, open);
      case SearchKind.label:
        // Labels are found through "Add to search:" (design tonal-search-query.js), so the index
        // has no label docs.
        return const SizedBox.shrink();
    }
  }

  Widget _listRow(
    BuildContext context,
    SearchActions actions,
    List<(int, int)> nameRanges,
    VoidCallback? Function(void Function()? action) open,
  ) {
    final l10n = AppLocalizations.of(context);
    final doc = hit.doc;
    final (kind, id) = parsePlaylistKey(doc.key);
    final (IconData icon, String subtitle, void Function()? onTap) = switch (kind) {
      SearchListKind.favourites => (
        AppIcons.favorite,
        l10n.searchFavouritesRow(doc.count),
        actions.onOpenFavourites == null ? null : () => actions.onOpenFavourites!(context),
      ),
      SearchListKind.playlist => (
        AppIcons.queueMusic,
        l10n.searchPlaylistRow(doc.count),
        actions.onOpenPlaylist == null
            ? null
            : () => actions.onOpenPlaylist!(context, int.parse(id)),
      ),
      SearchListKind.smartPlaylist => (
        AppIcons.autoAwesome,
        l10n.searchSmartPlaylistRow(doc.count),
        actions.onOpenSmartPlaylist == null
            ? null
            : () => actions.onOpenSmartPlaylist!(context, id),
      ),
      SearchListKind.soundMix => (
        AppIcons.graphicEq,
        l10n.searchSoundMixRow(doc.count),
        actions.onOpenSoundMix == null ? null : () => actions.onOpenSoundMix!(context, id),
      ),
    };
    final isFavourites = kind == SearchListKind.favourites;
    return SearchResultRow(
      leading: SearchTile(icon: icon, isFilled: isFavourites, isPrimary: isFavourites),
      title: doc.mainText,
      titleRanges: nameRanges,
      subtitle: subtitle,
      trailingIcon: AppIcons.chevronRight,
      onTap: open(onTap),
    );
  }

  /// A song: its artist under the title, or "Artist · Album" when the album matched.
  Widget _songRow(BuildContext context, WidgetRef ref, SearchSong song) {
    final l10n = AppLocalizations.of(context);
    final hasArtist = !isUnknownArtist(song.artist);
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    // After a tag edit the old match stays for a moment: its letters are not in the new text.
    List<(int, int)> rangesIn(String shown, int field) {
      final fields = hit.doc.fields;
      return field < fields.length && fields[field].text == shown
          ? matchRanges(hit, field)
          : const [];
    }

    final artistRanges = hasArtist ? rangesIn(song.artist, songArtistField) : const <(int, int)>[];
    final albumRanges = rangesIn(song.album, songAlbumField);
    final showsAlbum = song.album.trim().isNotEmpty && albumRanges.isNotEmpty;
    final String subtitle;
    final List<(int, int)> subtitleRanges;
    if (showsAlbum) {
      subtitle = l10n.searchArtistAndAlbum(artist, song.album);
      final artistAt = placeholderOffset((value) => l10n.searchArtistAndAlbum(value, song.album));
      final albumAt = placeholderOffset((value) => l10n.searchArtistAndAlbum(artist, value));
      subtitleRanges = [
        ...shiftRanges(artistRanges, artistAt),
        ...shiftRanges(albumRanges, albumAt),
      ]..sort((a, b) => a.$1.compareTo(b.$1));
    } else {
      subtitle = artist;
      subtitleRanges = artistRanges;
    }
    final nowPlaying = ref.watch(
      searchNowPlayingProvider.select((state) {
        final value = state.value;
        if (value == null || value.songId != song.id) return null;
        return value.isPlaying;
      }),
    );
    return SearchResultRow(
      leading: _SongArt(
        seedKey: '${song.id}',
        title: song.title,
        mediaStoreIds: [?song.mediaStoreId],
      ),
      title: song.title,
      titleRanges: rangesIn(song.title, songTitleField),
      subtitle: subtitle,
      subtitleRanges: subtitleRanges,
      subtitleIsMuted: !hasArtist && !showsAlbum,
      trailing: formatSongDuration(Duration(milliseconds: song.durationMs)),
      isNowPlaying: nowPlaying != null,
      isPlaying: nowPlaying ?? false,
      onTap: () {
        final search = ref.read(provider);
        ref
            .read(provider.notifier)
            .playSongResult(
              hit.doc.key,
              listName: l10n.searchPlayingFrom(
                search.query,
                search.hasBlocks ? search.blocks : const [],
              ),
            );
      },
      onMore: (rowContext) {
        onMenuOpening();
        showRowMenu(
          rowContext,
          searchSongMenuItems(
            pageContext: pageContext,
            actions: ref.read(searchActionsProvider),
            deleteSongs: ref.read(deleteSongsProvider),
            openSongFile: ref.read(songFileMenuProvider),
            song: song,
          ),
        );
      },
    );
  }
}
