import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/platform/artwork_cache.dart';

/// Present songs of [songIds], by title (ties by id).
Future<List<LibrarySong>> loadStyleSongs(
  LibraryRepository library,
  List<int> songIds,
) async {
  final songs = [...await library.librarySongsByIds(songIds.toSet().toList())];
  return songs..sort((a, b) {
    final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
  });
}

/// Rows for a list of song ids; reloads when the list changes.
final styleSongsProvider = FutureProvider.autoDispose
    .family<List<LibrarySong>, StyleSongIds>(
      (ref, ids) =>
          loadStyleSongs(ref.watch(libraryRepositoryProvider), ids.songIds),
    );

/// A list of song ids usable as a provider key (compared by value).
@immutable
class StyleSongIds {
  const StyleSongIds(this.songIds);
  final List<int> songIds;

  @override
  bool operator ==(Object other) =>
      other is StyleSongIds && listEquals(other.songIds, songIds);

  @override
  int get hashCode => Object.hashAll(songIds);
}

/// Cover size in pixels for a 52 dp row cover at up to 3× density.
const int styleRowArtworkPx = 160;

/// A song row on a style page, with its cover. [onLongPress] opens the song
/// menu (spec §6.12: long-press on a style page).
class StyleSongRow extends ConsumerWidget {
  const StyleSongRow({
    super.key,
    required this.song,
    this.onTap,
    this.onMore,
    this.onLongPress,
  });

  final LibrarySong song;
  final VoidCallback? onTap;
  final VoidCallback? onMore;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = ref
        .watch(
          artworkProvider((
            mediaStoreId: song.mediaStoreId,
            sizePx: styleRowArtworkPx,
          )),
        )
        .value;
    final row = SongRow(
      title: song.title,
      artist: song.artist,
      duration: Duration(milliseconds: song.durationMs),
      cover: CoverArt(
        seedKey: '${song.id}',
        title: song.title,
        artworkBytes: artwork,
      ),
      onTap: onTap,
      onMore: onMore,
    );
    return onLongPress == null
        ? row
        : GestureDetector(onLongPress: onLongPress, child: row);
  }
}
