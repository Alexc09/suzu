import 'package:flutter/widgets.dart';

import '../../../core/theme/map_colors.dart';
import '../../../data/music_map/map_kind.dart';
import '../../../data/music_map/music_map.dart';
import '../town/town_painter.dart';
import '../town/town_scene.dart';

/// The town is laid out this many times bigger than the picture, which shows its upper part: big
/// enough houses to see that it is a town, and no neighbourhood cut off at the lower edge.
const _shrink = 3.1;

/// The picture has no signs, but the layout wants a size for each.
const _signRoom = (board: Size(8, 2), numbers: Size.zero);

/// A small town in the theme's colours, the same for everyone: a picture, not a map of the
/// library.
class SmallTownPicture extends StatelessWidget {
  const SmallTownPicture({super.key});

  static const size = Size(88, 64);

  static final TownScene _scene = _smallTown();

  @override
  Widget build(BuildContext context) {
    final colors = MapColors.of(context);
    return RepaintBoundary(
      child: SizedBox.fromSize(
        size: size,
        child: FittedBox(
          child: CustomPaint(
            size: size * _shrink,
            painter: GrassPainter(colors),
            foregroundPainter: TownPainter(scene: _scene, colors: colors),
          ),
        ),
      ),
    );
  }
}

TownScene _smallTown() {
  const songsByGenre = {'Pop': 3, 'Latin': 2, 'Classical': 2};
  final songIdsByKind = <MapKind, List<int>>{};
  var nextId = 1;
  for (final MapEntry(key: genre, value: songs) in songsByGenre.entries) {
    songIdsByKind[MapKind(genre)] = [for (var i = 0; i < songs; i++) nextId++];
  }
  return TownScene.of(
    MusicMap(songIdsByKind: songIdsByKind, notYetSongIds: const [], mixSongIds: const []),
    signs: {for (final kind in songIdsByKind.keys) kind: _signRoom},
    width: SmallTownPicture.size.width * _shrink,
    room: SmallTownPicture.size.height * _shrink,
  );
}
