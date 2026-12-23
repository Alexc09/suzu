import 'package:flutter/material.dart';

import '../cover_flight/cover_place.dart';
import '../format/artist_name.dart';
import '../l10n/app_localizations.dart';
import '../speed_pitch/speed_badge.dart';
import '../theme/app_theme.dart';
import 'song_cover.dart';

/// One song as the mini player shows it.
@immutable
class MiniPlayerSong {
  const MiniPlayerSong({required this.cover, required this.title, required this.artist});

  final CoverArt cover;
  final String title;

  /// Null or empty shows "Unknown artist".
  final String? artist;

  bool hasSameWords(MiniPlayerSong other) => other.title == title && other.artist == artist;

  /// Whether both are the same song with its own cover; the picture may still be missing in one.
  bool isSameSong(MiniPlayerSong other) =>
      hasSameWords(other) && other.cover.seedKey == cover.seedKey;

  @override
  bool operator ==(Object other) =>
      other is MiniPlayerSong && other.cover == cover && hasSameWords(other);

  @override
  int get hashCode => Object.hash(cover, title, artist);
}

/// The round cover, the title and the artist in the mini player.
class MiniPlayerSongRow extends StatelessWidget {
  const MiniPlayerSongRow({
    super.key,
    required this.song,
    required this.speedBadge,
    required this.onSpeedBadgeTap,
    this.coverPlace,
  });

  final MiniPlayerSong song;
  final String? speedBadge;
  final VoidCallback? onSpeedBadgeTap;
  final CoverPlace? coverPlace;

  static const double _coverSize = 48;
  static const double _coverGap = 12;

  @override
  Widget build(BuildContext context) {
    final text = context.appText;
    final onGlass = context.colors.onSurface;
    final art = song.cover;
    final cover = SongCover(art: art, size: _coverSize, radius: _coverSize / 2);
    final place = coverPlace;
    return Row(
      children: [
        if (place == null)
          cover
        else
          CoverPlaceBox(place: place, radius: _coverSize / 2, art: art, child: cover),
        const SizedBox(width: _coverGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.miniPlayerTitle.copyWith(color: onGlass),
              ),
              _ArtistLine(
                artist: shownArtist(song.artist, AppLocalizations.of(context).unknownArtist),
                // Not the muted colour: grey can't stay readable over moving covers.
                style: text.miniPlayerArtist.copyWith(color: onGlass),
                speedBadge: speedBadge,
                onSpeedBadgeTap: onSpeedBadgeTap,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The artist, after the small speed badge when speed or pitch is not normal.
class _ArtistLine extends StatelessWidget {
  const _ArtistLine({
    required this.artist,
    required this.style,
    required this.speedBadge,
    required this.onSpeedBadgeTap,
  });

  final String artist;
  final TextStyle style;
  final String? speedBadge;
  final VoidCallback? onSpeedBadgeTap;

  /// Design `.sp-badge.sm { margin-right: 6px }`.
  static const double _badgeGap = 6;

  @override
  Widget build(BuildContext context) {
    final artistText = Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final badge = speedBadge;
    final onTap = onSpeedBadgeTap;
    if (badge == null || onTap == null) return artistText;
    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: constraints.maxWidth - _badgeGap),
            // At large text on a narrow phone the badge can be wider than the line.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SpeedBadge(text: badge, onTap: onTap, size: SpeedBadgeSize.small),
            ),
          ),
          const SizedBox(width: _badgeGap),
          Flexible(child: artistText),
        ],
      ),
    );
  }
}
