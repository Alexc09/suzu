import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/now_playing_song.dart';

import 'package:music_player/data/queries/library_song.dart';

/// Cover size in pixels for a 52 dp row cover at up to 3× density.
const int libraryRowArtworkPx = 160;

/// A Library song row: the shared [SongRow] with the song's cover and the
/// "now playing" look. Rebuilds only when this song starts or stops playing.
class LibrarySongRow extends ConsumerWidget {
  const LibrarySongRow({super.key, required this.song, this.onTap, this.onMore});

  final LibrarySong song;
  final VoidCallback? onTap;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = ref
        .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: libraryRowArtworkPx)))
        .value;
    final nowPlaying = ref.watch(
      nowPlayingSongProvider.select((state) {
        final value = state.value;
        if (value == null || value.songId != song.id) return null;
        return value.isPlaying;
      }),
    );
    return SongRow(
      title: song.title,
      artist: song.artist,
      duration: Duration(milliseconds: song.durationMs),
      cover: CoverArt(seedKey: '${song.id}', title: song.title, artworkBytes: artwork),
      isNowPlaying: nowPlaying != null,
      isPlaying: nowPlaying ?? false,
      onTap: onTap,
      onMore: onMore,
      songId: song.id,
    );
  }
}
