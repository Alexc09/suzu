import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/artist_name.dart';
import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/keeps_its_room.dart';
import '../../../core/widgets/song_cover.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/queries/library_song.dart';
import '../../../platform/artwork_cache.dart';
import '../../../platform/now_playing_song.dart';
import '../inside/round_button.dart' show insideArtworkPx;
import '../map_kind_names.dart';
import '../music_map_host.dart';
import '../music_map_provider.dart';

/// Under an open neighbourhood: [bar], or the card of the song that was tapped, in the bar's room so
/// that no cover moves. A song that leaves the neighbourhood takes its card along.
class MapInsideFoot extends ConsumerWidget {
  const MapInsideFoot({
    super.key,
    required this.kind,
    required this.tappedSongId,
    required this.isSideways,
    required this.onPlaySong,
    required this.onCloseCard,
    required this.bar,
  });

  final MapKind kind;
  final int? tappedSongId;

  /// The bar then hangs at the top of a column.
  final bool isSideways;
  final ValueChanged<int>? onPlaySong;
  final VoidCallback onCloseCard;
  final Widget bar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songId = tappedSongId;
    final song = songId == null
        ? null
        : ref
              .watch(mapSongsOfKindProvider(kind))
              .where((entry) => entry.song.id == songId)
              .firstOrNull
              ?.song;
    return Stack(
      alignment: isSideways ? Alignment.topCenter : Alignment.bottomCenter,
      children: [
        KeepsItsRoom(isVisible: song == null, child: bar),
        if (song != null)
          _SongCard(
            song: song,
            kind: kind,
            onPlay: () => onPlaySong?.call(song.id),
            onClose: onCloseCard,
          ),
      ],
    );
  }
}

/// The tapped song: its cover, title, artist and neighbourhood, what comes after it, Play or Pause, and Close (design
/// tonal-map.css `.mp-card`).
class _SongCard extends ConsumerWidget {
  const _SongCard({
    required this.song,
    required this.kind,
    required this.onPlay,
    required this.onClose,
  });

  final LibrarySong song;
  final MapKind kind;
  final VoidCallback onPlay;
  final VoidCallback onClose;

  static const _radius = 20.0;
  static const _minHeight = 76.0;
  static const _padding = EdgeInsetsDirectional.fromSTEB(10, 8, 4, 8);
  static const _coverSize = 52.0;
  static const _coverRadius = 12.0;
  static const _gap = 10.0;
  static const _lineGap = 2.0;
  static const _playIconSize = 30.0;
  static const _titleLines = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final playing = ref.watch(nowPlayingSongProvider).value;
    final isCurrent = playing?.songId == song.id;
    final isPlaying = isCurrent && playing!.isPlaying;
    final host = ref.read(musicMapHostProvider);
    // The same picture as the song's round button: it is in memory already.
    final artwork = artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: insideArtworkPx));
    return GlassPane(
      kind: GlassKind.undoCard,
      radius: _radius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: _minHeight),
        child: Padding(
          padding: _padding,
          child: Row(
            children: [
              ExcludeSemantics(
                child: SongCover(
                  art: CoverArt(
                    seedKey: '${song.id}',
                    title: song.title,
                    artworkBytes: ref.watch(artwork).value,
                  ),
                  size: _coverSize,
                  radius: _coverRadius,
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: _titleLines,
                        overflow: TextOverflow.ellipsis,
                        style: context.appText.mapHint.copyWith(color: colors.onSurface),
                      ),
                      const SizedBox(height: _lineGap),
                      Text(
                        l10n.mapSongCardMeta(
                          shownArtist(song.artist, l10n.unknownArtist),
                          mapKindName(l10n, kind),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.appText.mapNote.copyWith(color: colors.onSurfaceVariant),
                      ),
                      if (isCurrent && host.songsLikeItFollow(ref, kind, song.id)) ...[
                        const SizedBox(height: _lineGap),
                        Text(
                          l10n.mapSongCardNext,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.appText.mapNote.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: Icon(isPlaying ? AppIcons.pause : AppIcons.playArrow, fill: 1),
                iconSize: _playIconSize,
                color: colors.primary,
                tooltip: isPlaying ? l10n.pause : l10n.play,
                onPressed: isCurrent ? host.togglePlaying : onPlay,
              ),
              IconButton(
                icon: const Icon(AppIcons.close),
                color: colors.onSurfaceVariant,
                tooltip: l10n.close,
                onPressed: onClose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
