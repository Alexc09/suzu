import 'package:flutter/material.dart';

import '../../core/widgets/min_touch_target.dart';
import 'desk_progress_bar.dart';
import 'desk_scene.dart';
import 'desk_touch.dart';

/// A line with a dot to drag through the song, 48 high for the finger.
class DeskSeekLine extends StatelessWidget {
  const DeskSeekLine({super.key, required this.data, required this.bar});

  static const double _height = 48;

  /// Half of the dot stands out over the line's end.
  static const double _dotOverhang = 7;

  final DeskSceneData data;
  final DeskProgressBar bar;

  @override
  Widget build(BuildContext context) => SideTouchReach(
    reach: _dotOverhang,
    child: DeskDragArea(
      data: data,
      isSpoken: true,
      child: SizedBox(
        height: _height,
        child: Center(child: bar),
      ),
    ),
  );
}
