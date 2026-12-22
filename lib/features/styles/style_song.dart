import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/song_row.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/platform/artwork_cache.dart';

import '../../shared/song_lists/library_songs.dart';

/// The present songs of [songIds] in [byId], by title (ties by id).
List<LibrarySong> _byTitle(Map<int, LibrarySong> byId, List<int> songIds) {
  final songs = [
    for (final id in songIds.toSet())
      if (byId[id] case final song?) (title: song.title.toLowerCase(), song: song),
  ];
  songs.sort((a, b) {
    final byTitle = a.title.compareTo(b.title);
    return byTitle != 0 ? byTitle : a.song.id.compareTo(b.song.id);
  });
  return [for (final (title: _, :song) in songs) song];
}

/// Rows for a list of song ids, taken from the Library's live songs: they follow every change of a
/// song, and another list of ids has its rows at once, without a frame of loading rows.
final styleSongsProvider = Provider.autoDispose.family<AsyncValue<List<LibrarySong>>, StyleSongIds>(
  (ref, ids) => ref.watch(librarySongsByIdProvider).whenData((byId) => _byTitle(byId, ids.songIds)),
);

/// A list of song ids usable as a provider key (compared by value).
@immutable
class StyleSongIds {
  const StyleSongIds(this.songIds);
  final List<int> songIds;

  @override
  bool operator ==(Object other) => other is StyleSongIds && listEquals(other.songIds, songIds);

  @override
  int get hashCode => Object.hashAll(songIds);
}

/// Cover size in pixels for a 52 dp row cover at up to 3× density.
const int styleRowArtworkPx = 160;

/// A song row on a style page, with its cover. Selectable inside a `SelectableSongList` (a
/// long-press starts selection mode; the song menu is on ⋮ only).
class StyleSongRow extends StatelessWidget {
  const StyleSongRow({super.key, required this.song, this.onTap, this.onMore});

  final LibrarySong song;
  final VoidCallback? onTap;
  final VoidCallback? onMore;

  @override
  Widget build(BuildContext context) {
    return SongRow(
      title: song.title,
      artist: song.artist,
      duration: Duration(milliseconds: song.durationMs),
      cover: CoverArt(seedKey: '${song.id}', title: song.title),
      artwork: artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: styleRowArtworkPx)),
      onTap: onTap,
      onMore: onMore,
      songId: song.id,
    );
  }
}

/// A song the user took out of a label, under "Removed by you" (design tonal-styles.css
/// `.sty-rm`): its cover faded to 55 %, the title muted, "You said: not K-pop", and a small
/// outlined button ([action]: "Put back").
class RemovedSongRow extends ConsumerWidget {
  const RemovedSongRow({
    super.key,
    required this.song,
    required this.subtitle,
    required this.action,
  });

  final LibrarySong song;
  final String subtitle;
  final Widget action;

  static const double _coverOpacity = 0.55;
  static const double _gap = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).extension<AppTextStyles>()!;
    final artwork = ref
        .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: styleRowArtworkPx)))
        .value;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.listSide,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            Opacity(
              opacity: _coverOpacity,
              child: SongCover(
                art: CoverArt(seedKey: '${song.id}', title: song.title, artworkBytes: artwork),
                size: AppSizes.rowCover,
                radius: AppRadii.cover,
              ),
            ),
            const SizedBox(width: _gap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    song.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.rowTitle.copyWith(color: colors.onSurfaceVariant),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _gap),
            action,
          ],
        ),
      ),
    );
  }
}
