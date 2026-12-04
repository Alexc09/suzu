import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/platform/audio_permission_denied_exception.dart';
import 'package:music_player/platform/providers.dart';

import 'library_song.dart';

/// Cover bytes for a 52 dp row cover at up to 3× density.
const int _rowArtworkSizePx = 160;

/// One song's cover, loaded when its row is built and freed when it scrolls
/// away. Null when the song has no cover.
final libraryArtworkProvider = FutureProvider.autoDispose.family<Uint8List?, int>((
  ref,
  mediaStoreId,
) async {
  try {
    return await ref
        .watch(libraryServiceProvider)
        .loadArtwork(mediaStoreId, _rowArtworkSizePx);
  } on AudioPermissionDeniedException {
    return null; // Without music access the default cover shows; Home shows the banner.
  }
});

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
    final artwork = ref.watch(libraryArtworkProvider(song.mediaStoreId)).value;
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
