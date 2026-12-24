import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/artist_name.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/map_colors.dart';
import '../../../core/widgets/song_cover.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/providers.dart';
import '../../../platform/artwork_cache.dart';
import '../../../platform/now_playing_song.dart';
import '../bubbles/bubble_tuning.dart';
import '../inside/inside_song.dart';
import '../inside/inside_view.dart';
import '../inside/round_button.dart' show insideArtworkPx;
import '../layout/stable_random.dart';
import '../map_kind_names.dart';
import '../music_map_provider.dart';

/// The room kept for the sign, at normal text size.
const _signHeight = 46.0;
const _largestSignScale = 1.3;
const _nameSize = 13.0;

/// The open neighbourhood with its songs, its colours and its name sign. When its last song goes,
/// it keeps showing the last songs it had, until it is gone itself.
class MapInside extends ConsumerStatefulWidget {
  const MapInside({
    super.key,
    required this.kind,
    required this.shade,
    required this.songCount,
    required this.onSongTap,
    required this.onMoreTap,
    required this.onClose,
    this.signKey,
  });

  final MapKind kind;

  /// As in [mapKindShades].
  final int shade;
  final int songCount;

  /// The song's id. Null: a cover only says which song it is.
  final ValueChanged<int>? onSongTap;

  /// Null: "and N more" only says how many there are.
  final VoidCallback? onMoreTap;

  /// A tap beside the covers.
  final VoidCallback onClose;

  /// On the sign's semantics, to send a screen reader there.
  final Key? signKey;

  @override
  ConsumerState<MapInside> createState() => _MapInsideState();
}

class _MapInsideState extends ConsumerState<MapInside> {
  List<MapSong>? _from;
  String? _unknownArtist;
  List<InsideSong> _songs = const [];

  /// [InsideView] compares lists by identity, so each list of songs is turned into one only once.
  List<InsideSong> _songsOf(List<MapSong> from, String unknownArtist) {
    if (from.isEmpty || (identical(from, _from) && unknownArtist == _unknownArtist)) return _songs;
    _from = from;
    _unknownArtist = unknownArtist;
    return _songs = [
      for (final (:song, :plays) in from)
        InsideSong(
          id: song.id,
          title: song.title,
          artist: shownArtist(song.artist, unknownArtist),
          plays: plays,
          cover: CoverArt(seedKey: '${song.id}', title: song.title),
          artwork: artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: insideArtworkPx)),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = MapColors.of(context);
    final own = colors.ofGenre(widget.kind.genre, shade: widget.shade);
    final playing = ref.watch(nowPlayingSongProvider).value;
    final bubbles = ref.watch(tuningProvider.select((tuning) => tuning.musicMap));
    final name = mapKindName(l10n, widget.kind);
    final onSongTap = widget.onSongTap;
    return InsideView(
      songs: _songsOf(ref.watch(mapSongsOfKindProvider(widget.kind)), l10n.unknownArtist),
      currentSongId: playing?.songId,
      isPlaying: playing?.isPlaying ?? false,
      seed: stableHash(widget.kind.name),
      colors: InsideColors(
        ground: own.ground,
        groundEdge: own.groundEdge,
        tree: colors.tree,
        shade: colors.shade,
        ring: own.coverRing,
        lit: colors.litWindow,
        onLit: MapColors.onLitWindow,
        glow: MapColors.playingGlow,
      ),
      bubbles: BubbleTuning.from(bubbles),
      onSongTap: onSongTap == null ? null : (song) => onSongTap(song.id),
      onMoreTap: widget.onMoreTap,
      onGroundTap: widget.onClose,
      signHeight: _signHeight * math.max(1, _signScaler(context).scale(_nameSize) / _nameSize),
      sign: Semantics(
        key: widget.signKey,
        container: true,
        label: l10n.mapInsideLabel(name, l10n.mapSongs(widget.songCount)),
        excludeSemantics: true,
        child: _NameSign(name: name, edge: own.signEdge),
      ),
    );
  }
}

TextScaler _signScaler(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _largestSignScale);

class _NameSign extends StatelessWidget {
  const _NameSign({required this.name, required this.edge});

  final String name;
  final Color edge;

  static const _padding = EdgeInsets.symmetric(horizontal: 12, vertical: 5);
  static const _corner = 9.0;
  static const _edgeWidth = 1.5;
  static const _shadow = BoxShadow(offset: Offset(0, 2), blurRadius: 6, spreadRadius: -2);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(_corner),
      border: Border.all(color: edge, width: _edgeWidth),
      boxShadow: [_shadow.copyWith(color: MapColors.signShadow)],
    ),
    child: Padding(
      padding: _padding,
      child: Text(
        name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textScaler: _signScaler(context),
        style: context.appText.mapInsideSign.copyWith(color: context.colors.onSurface),
      ),
    ),
  );
}
