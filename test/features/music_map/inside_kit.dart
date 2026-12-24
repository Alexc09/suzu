import 'package:flutter/material.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/features/music_map/inside/inside_song.dart';
import 'package:music_player/features/music_map/inside/inside_view.dart';

import '../../core/ui_test_kit.dart';

const testColors = InsideColors(
  ground: Color(0xFFCFE3C4),
  ring: Color(0xFF5E8F4C),
  lit: Color(0xFFFFC861),
  onLit: Color(0xFF4A3000),
  glow: Color(0xFFFFB038),
);

const _titles = [
  'Paper Lanterns',
  'Night Bus',
  'Glass Harbour',
  'Slow Orchard',
  'Tin Kites',
  'Umber',
];

/// Made-up songs, the most played first; eight at a time have the same plays.
List<InsideSong> madeUpSongs(int count, {int? onceMore}) => [
  for (var i = 0; i < count; i++)
    InsideSong(
      id: 100 + i * 7,
      title: '${_titles[i % _titles.length]} $i',
      artist: 'The Examples',
      plays: 1000 - i ~/ 8 * 10 + (100 + i * 7 == onceMore ? 1 : 0),
      cover: CoverArt(seedKey: '${100 + i * 7}', title: _titles[i % _titles.length]),
    ),
];

/// What the view was asked to do.
class Taps {
  final List<int> songs = [];
  int more = 0;
}

Widget insideApp({
  required List<InsideSong> songs,
  required Taps taps,
  int? current,
  bool isPlaying = true,
  bool disableAnimations = false,
  Size? size,
  InsideColors colors = testColors,
  Brightness brightness = Brightness.light,
  double textScale = 1,
  Widget? sign,
}) {
  final view = InsideView(
    songs: songs,
    currentSongId: current,
    isPlaying: isPlaying,
    seed: 5,
    colors: colors,
    sign: sign,
    onSongTap: (song) => taps.songs.add(song.id),
    onMoreTap: () => taps.more++,
  );
  return themedApp(
    size == null
        ? view
        : Center(
            child: SizedBox.fromSize(size: size, child: view),
          ),
    disableAnimations: disableAnimations,
    brightness: brightness,
    textScale: textScale,
  );
}
