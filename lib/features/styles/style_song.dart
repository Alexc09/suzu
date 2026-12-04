import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/platform/audio_permission_denied_exception.dart';
import 'package:music_player/platform/providers.dart';

/// The columns a style page row needs.
@immutable
class StyleSong {
  const StyleSong({
    required this.id,
    required this.mediaStoreId,
    required this.title,
    required this.artist,
    required this.durationMs,
  });

  final int id;
  final int mediaStoreId;
  final String title;
  final String artist;
  final int durationMs;
}

/// Present songs of [songIds], by title (ties by id). Only the row columns
/// are read. Lives here until `lib/data/queries/song_queries.dart` has a
/// slim "songs by ids" query (requested in the screen report).
Future<List<StyleSong>> loadStyleSongs(
  AppDatabase db,
  List<int> songIds,
) async {
  if (songIds.isEmpty) return const [];
  final s = db.songs;
  final query = db.selectOnly(s)
    ..addColumns([s.id, s.mediaStoreId, s.title, s.artist, s.durationMs])
    ..where(s.id.isIn(songIds) & s.isMissing.equals(false));
  final songs = [
    for (final row in await query.get())
      StyleSong(
        id: row.read(s.id)!,
        mediaStoreId: row.read(s.mediaStoreId)!,
        title: row.read(s.title)!,
        artist: row.read(s.artist)!,
        durationMs: row.read(s.durationMs)!,
      ),
  ];
  return songs..sort((a, b) {
    final byTitle = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return byTitle != 0 ? byTitle : a.id.compareTo(b.id);
  });
}

/// Rows for a list of song ids; reloads when the list changes.
final styleSongsProvider = FutureProvider.autoDispose
    .family<List<StyleSong>, StyleSongIds>(
      (ref, ids) => loadStyleSongs(ref.watch(databaseProvider), ids.songIds),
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

/// Cover bytes for a 52 dp row cover at up to 3× density.
const int _rowArtworkSizePx = 160;

final _styleArtworkProvider = FutureProvider.autoDispose
    .family<Uint8List?, int>((ref, mediaStoreId) async {
      try {
        return await ref
            .watch(libraryServiceProvider)
            .loadArtwork(mediaStoreId, _rowArtworkSizePx);
      } on AudioPermissionDeniedException {
        return null; // Without music access the default cover shows.
      }
    });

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

  final StyleSong song;
  final VoidCallback? onTap;
  final VoidCallback? onMore;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artwork = ref.watch(_styleArtworkProvider(song.mediaStoreId)).value;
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
