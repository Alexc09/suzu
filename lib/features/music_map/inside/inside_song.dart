import 'package:flutter/material.dart';

import '../../../core/widgets/song_cover.dart';

/// One song of the open neighbourhood.
@immutable
class InsideSong {
  const InsideSong({
    required this.id,
    required this.title,
    required this.artist,
    required this.plays,
    required this.cover,
  });

  final int id;
  final String title;

  /// As shown, also when the artist is not known.
  final String artist;
  final int plays;
  final CoverArt cover;
}

/// The neighbourhood's own colours. Everything else comes from the theme.
@immutable
class InsideColors {
  const InsideColors({
    required this.ground,
    required this.ring,
    required this.lit,
    required this.onLit,
    required this.glow,
  });

  /// The oval patch the covers stand on.
  final Color ground;

  /// The thin ring round every cover.
  final Color ring;

  /// The ring and the small mark of the song playing, and the bars on that mark.
  final Color lit;
  final Color onLit;

  /// The light round the song playing.
  final Color glow;
}
