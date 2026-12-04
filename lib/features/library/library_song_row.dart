import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/platform/artwork_cache.dart';
import 'package:music_player/platform/providers.dart';

import 'package:music_player/data/queries/library_song.dart';

/// Cover size in pixels for a 52 dp row cover at up to 3× density.
const int libraryRowArtworkPx = 160;

/// The song that plays now and whether it is playing (not paused).
final libraryNowPlayingProvider =
    StreamProvider<({int? songId, bool isPlaying})>((ref) {
      final player = ref.watch(playerServiceProvider);
      final initial = player.state;
      return Stream.value((
        songId: initial.currentSongId,
        isPlaying: initial.isPlaying,
      )).followedBy(
        player.states.map(
          (s) => (songId: s.currentSongId, isPlaying: s.isPlaying),
        ),
      );
    });

extension<T> on Stream<T> {
  Stream<T> followedBy(Stream<T> next) async* {
    yield* this;
    yield* next;
  }
}

/// A Library song row: the shared [SongRow] with the song's cover and the
/// "now playing" look. Rebuilds only when this song starts or stops playing.
class LibrarySongRow extends ConsumerWidget {
  const LibrarySongRow({
    super.key,
    required this.song,
    this.onTap,
    this.onMore,
  });

  final LibrarySong song;
  final VoidCallback? onTap;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = ref
        .watch(
          artworkProvider((
            mediaStoreId: song.mediaStoreId,
            sizePx: libraryRowArtworkPx,
          )),
        )
        .value;
    final nowPlaying = ref.watch(
      libraryNowPlayingProvider.select((state) {
        final value = state.value;
        if (value == null || value.songId != song.id) return null;
        return value.isPlaying;
      }),
    );
    return SongRow(
      title: song.title,
      artist: song.artist,
      duration: Duration(milliseconds: song.durationMs),
      cover: CoverArt(
        seedKey: '${song.id}',
        title: song.title,
        artworkBytes: artwork,
      ),
      isNowPlaying: nowPlaying != null,
      isPlaying: nowPlaying ?? false,
      onTap: onTap,
      onMore: onMore,
    );
  }
}
