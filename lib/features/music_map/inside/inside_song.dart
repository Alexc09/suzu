import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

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
    this.artwork,
  });

  final int id;
  final String title;

  /// As shown, also when the artist is not known.
  final String artist;
  final int plays;
  final CoverArt cover;

  /// The picture for [cover], loaded only while the song has a button.
  final ProviderListenable<AsyncValue<Uint8List?>>? artwork;
}

/// The neighbourhood's own colours. Everything else comes from the theme.
@immutable
class InsideColors {
  const InsideColors({
    required this.ground,
    required this.groundEdge,
    required this.tree,
    required this.shade,
    required this.ring,
    required this.lit,
    required this.onLit,
    required this.glow,
  });

  /// The oval patch the covers stand on.
  final Color ground;
  final Color groundEdge;

  /// The trees on the ground, and their shadows.
  final Color tree;
  final Color shade;

  /// The thin ring round every cover.
  final Color ring;

  /// The ring and the small mark of the song playing, and the bars on that mark.
  final Color lit;
  final Color onLit;

  /// The light round the song playing.
  final Color glow;
}
