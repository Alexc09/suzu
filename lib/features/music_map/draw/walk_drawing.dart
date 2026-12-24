import 'package:flutter/widgets.dart';

import '../../../data/music_map/map_kind.dart';
import '../layout/walk_line.dart';
import '../town/town_scene.dart';

/// The line under the finger while a walk is drawn. Tells its listeners about every change of the
/// line, so that only the line is painted again.
class WalkDrawing extends ChangeNotifier {
  WalkLine? _line;
  TownScene? _scene;

  /// Null while no finger draws.
  WalkLine? get line => _line;

  /// The stops reached so far in [scene]; none when the line belongs to another one.
  List<MapKind> stopsIn(TownScene scene) =>
      identical(scene, _scene) ? _line?.stops ?? const [] : const [];

  /// A new line over [scene], without points.
  void start(TownScene scene, WalkLine line) {
    _scene = scene;
    _line = line;
  }

  /// The finger is at [point] in the town. Whether it has reached a new stop there.
  bool moveTo(Offset point) {
    final line = _line;
    if (line == null) return false;
    final before = line.stopStarts.length;
    if (line.add(point)) notifyListeners();
    return line.stopStarts.length > before;
  }

  void drop() {
    if (_line == null) return;
    _line = null;
    _scene = null;
    notifyListeners();
  }
}
