import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/widgets/min_touch_target.dart';
import 'desk_scene.dart';

/// One scene of "Suzu on your desk", as large as the room it gets.
///
/// Every scene is laid out on a canvas of one fixed size and then scaled, so that it looks the same
/// on a small phone, a tablet and in the small pictures. Holds nothing of the page (no route,
/// buttons or system bars): a screen saver can show it too.
class DeskStage extends StatefulWidget {
  const DeskStage({
    super.key,
    required this.scene,
    required this.data,
    this.drift = Offset.zero,
    this.isSmallPicture = false,
  });

  static const Size uprightCanvas = Size(412, 915);
  static const Size sidewaysCanvas = Size(915, 412);

  final DeskScene scene;
  final DeskSceneData data;

  /// Moves the scene, not its backdrop, a few dp away from its place, against burn-in.
  final Offset drift;

  /// A picture to choose the scene by: never dimmed or moved, and silent for a screen reader, and
  /// its parts can't be touched.
  final bool isSmallPicture;

  @override
  State<DeskStage> createState() => _DeskStageState();
}

class _DeskStageState extends State<DeskStage> {
  /// CSS `brightness(.36) saturate(.55) sepia(.3)` in one step (design tonal-desk.css).
  static const _nightFilter = ColorFilter.matrix([
    0.2001, 0.1737, 0.0241, 0, 0, //
    0.0573, 0.3022, 0.0224, 0, 0, //
    0.0500, 0.1454, 0.1578, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  /// Keeps the scene's state while the night filter comes and goes: the record must not jump back.
  final _pictureKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final isDimmed = widget.data.isNight && !widget.isSmallPicture;
    final picture = KeyedSubtree(key: _pictureKey, child: _buildPicture());
    return ClipRect(
      child: ExcludeSemantics(
        excluding: widget.isSmallPicture,
        child: isDimmed ? ColorFiltered(colorFilter: _nightFilter, child: picture) : picture,
      ),
    );
  }

  Widget _buildPicture() => Stack(
    key: ValueKey(widget.scene.id),
    fit: StackFit.expand,
    children: [
      RepaintBoundary(child: DecoratedBox(decoration: widget.scene.backdrop(widget.data))),
      Transform.translate(
        offset: widget.isSmallPicture ? Offset.zero : widget.drift,
        child: LayoutBuilder(builder: _buildCanvas),
      ),
    ],
  );

  Widget _buildCanvas(BuildContext context, BoxConstraints room) {
    final canvas = widget.data.isUpright ? DeskStage.uprightCanvas : DeskStage.sidewaysCanvas;
    final scale = math.min(room.maxWidth / canvas.width, room.maxHeight / canvas.height);
    final media = MediaQuery.of(context);
    return FittedBox(
      child: SizedBox.fromSize(
        size: canvas,
        // Pictures decode as many pixels as they show after the scaling.
        child: MediaQuery(
          data: media.copyWith(devicePixelRatio: media.devicePixelRatio * scale),
          child: DefaultTextStyle(
            style: const TextStyle(decoration: TextDecoration.none),
            child: RepaintBoundary(
              child: IgnorePointer(
                ignoring: widget.isSmallPicture,
                child: ExcludeFocus(
                  excluding: widget.isSmallPicture,
                  child: MinTouchTargetArea(
                    child: Builder(builder: (context) => widget.scene.build(context, widget.data)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
