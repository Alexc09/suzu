import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/song_cover.dart';

/// The width of a card and of the lines under a picture.
const double tourCardWidth = 300;

/// The parts of a picture below each other (prototype `.tr-art { gap: 14px }`).
class TourPictureParts extends StatelessWidget {
  const TourPictureParts(this.children, {super.key});

  final List<Widget> children;

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) =>
      Column(mainAxisSize: MainAxisSize.min, spacing: _gap, children: children);
}

/// The made-up songs, by their id in `featureTourSampleSong`.
enum TourSampleSong {
  a,
  b,
  c,
  d,
  e,
  f;

  String title(AppLocalizations l10n) => l10n.featureTourSampleSong(name);
  String artist(AppLocalizations l10n) => l10n.featureTourSampleArtist(name);
}

/// The coloured cover of a made-up song.
class TourCover extends StatelessWidget {
  const TourCover(this.song, {super.key, required this.size, required this.radius});

  /// `.tr-cv-big`.
  const TourCover.big(this.song, {super.key}) : size = 132, radius = 20;

  final TourSampleSong song;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) => SongCover(
    art: CoverArt(
      // With this prefix the six songs get six colours.
      seedKey: 'sample${song.name}',
      title: song.title(AppLocalizations.of(context)),
    ),
    size: size,
    radius: radius,
  );
}

/// A song's title and artist (prototype `.tr-song`).
class TourSongWords extends StatelessWidget {
  const TourSongWords(this.song, {super.key, required this.alignment});

  final TourSampleSong song;
  final CrossAxisAlignment alignment;

  static const double _titleSize = 16;
  static const double _titleLineHeight = 22;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: [
        Text(
          song.title(l10n),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.appText.rowTitle.copyWith(
            fontSize: _titleSize,
            height: _titleLineHeight / _titleSize,
            fontWeight: AppFontWeights.semiBoldPlus,
            color: context.colors.onSurface,
          ),
        ),
        Text(
          song.artist(l10n),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// An icon and a line under a picture (prototype `.tr-cap`).
class TourCaption extends StatelessWidget {
  const TourCaption({super.key, required this.icon, required this.text, this.iconColor});

  final IconData icon;
  final String text;

  /// Null: `primary`.
  final Color? iconColor;

  static const double _iconSize = 18;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: tourCardWidth),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: _gap,
      children: [
        Icon(icon, size: _iconSize, color: iconColor ?? context.colors.primary),
        Flexible(
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ],
    ),
  );
}
