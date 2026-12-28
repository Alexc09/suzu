import 'package:flutter/foundation.dart';

/// What the parts of a scene can do when they are touched. The same as the page's own buttons, but
/// without showing or hiding those.
@immutable
class DeskActions {
  const DeskActions({
    this.playPause = _nothing,
    this.next = _nothing,
    this.previous = _nothing,
    this.close = _nothing,
    this.openScenes = _nothing,
    this.jumpTo = _nothingAt,
    this.beginDrag = _nothingAt,
    this.moveDrag = _nothingAt,
    this.endDrag = _nothing,
    this.cancelDrag = _nothing,
  });

  /// For small pictures and tests.
  static const none = DeskActions();

  final VoidCallback playPause;
  final VoidCallback next;
  final VoidCallback previous;
  final VoidCallback close;
  final VoidCallback openScenes;

  /// Jumps in the song, from 0 at its start to 1 at its end.
  final ValueChanged<double> jumpTo;

  /// While a drag lasts, the scene's progress shows its place; the player jumps at [endDrag].
  final ValueChanged<double> beginDrag;
  final ValueChanged<double> moveDrag;
  final VoidCallback endDrag;

  /// Back to where the song is.
  final VoidCallback cancelDrag;

  static void _nothing() {}
  static void _nothingAt(double share) {}
}
