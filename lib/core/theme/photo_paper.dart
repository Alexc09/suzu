import 'package:flutter/widgets.dart';

import 'oklch.dart';

/// The paper of the photo frames in Memories (`--mm-paper`, `--mm-ink`): the same warm white in
/// every colour theme, only darker in a dark one.
abstract final class PhotoPaper {
  static final Color _light = oklch(0.985, 0.006, 85);
  static final Color _dark = oklch(0.88, 0.012, 85);

  static Color of(Brightness brightness) => brightness == Brightness.dark ? _dark : _light;

  static final Color ink = oklch(0.25, 0.02, 60);
  static final Color fadedInk = ink.withValues(alpha: 0.72);

  /// `.mm-photo`, `.mm-ago-cov` and `.mm-snap`: the smaller the photo, the flatter it lies.
  static const List<BoxShadow> largeShadows = [
    BoxShadow(color: Color(0x1F000000), offset: Offset(0, 1), blurRadius: 2),
    BoxShadow(color: Color(0x24000000), offset: Offset(0, 10), blurRadius: 24),
  ];
  static const List<BoxShadow> mediumShadows = [
    BoxShadow(color: Color(0x29000000), offset: Offset(0, 3), blurRadius: 10),
  ];
  static const List<BoxShadow> smallShadows = [
    BoxShadow(color: Color(0x2E000000), offset: Offset(0, 2), blurRadius: 6),
  ];
}
