import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/map_colors.dart';
import '../../../platform/now_playing_song.dart';
import 'house_shape.dart';
import 'town_painter.dart';
import 'town_scene.dart';
import 'town_walk.dart';

/// The house of the song playing, also while it is paused, lit over the still town. Only this layer
/// is painted again at a song change. A song without a house of its own lights none.
class PlayingHouse extends ConsumerWidget {
  const PlayingHouse({
    super.key,
    required this.scene,
    required this.walk,
    required this.offWalkOpacity,
  });

  final TownScene scene;

  /// A house in a neighbourhood off this walk fades with it.
  final TownWalk? walk;
  final Animation<double> offWalkOpacity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songId = ref.watch(nowPlayingSongProvider.select((now) => now.value?.songId));
    final home = songId == null ? null : scene.houseOf(songId);
    final isOffWalk = walk?.offWalk.contains(home?.neighbourhood) ?? false;
    return RepaintBoundary(
      child: FadeTransition(
        opacity: isOffWalk ? offWalkOpacity : kAlwaysCompleteAnimation,
        child: CustomPaint(
          painter: PlayingHousePainter(house: home?.house, colors: MapColors.of(context)),
        ),
      ),
    );
  }
}

/// Every window of [house] lit and a warm glow round it (design tonal-map-town.css
/// `.tw-house.now`). [TownPainter] has painted the house itself.
class PlayingHousePainter extends CustomPainter {
  const PlayingHousePainter({required this.house, required this.colors});

  /// Null paints nothing.
  final TownHouse? house;
  final MapColors colors;

  /// A CSS shadow of 5 px has half of it as its sigma.
  static const _glowSigma = 2.5;

  @override
  void paint(Canvas canvas, Size size) {
    final house = this.house;
    if (house == null) return;
    canvas.save();
    moveToHouse(canvas, house);
    final light = Paint()..color = colors.litWindow;
    for (final window in HouseShape.windows) {
      canvas.drawPath(window, light);
    }
    canvas
      ..restore()
      ..drawPath(
        // In the town's own size: a glow is as wide round a small house as round a big one.
        HouseShape.outline.transform(houseTransform(house).storage),
        Paint()
          ..color = MapColors.playingGlow
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, _glowSigma),
      );
  }

  @override
  bool shouldRepaint(PlayingHousePainter oldDelegate) =>
      !identical(oldDelegate.house, house) || oldDelegate.colors != colors;
}
