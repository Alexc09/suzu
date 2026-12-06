import 'package:flutter/widgets.dart';

import '../../../core/theme/app_icons.dart';

/// The Playback page's own Material Symbols Rounded glyphs (codepoints read from the app's font,
/// assets/fonts/MaterialSymbolsRounded-Variable.ttf). Kept here, not in [AppIcons], so this page
/// adds no line to a shared file; move them to [AppIcons] when that file is free.
abstract final class PlaybackIcons {
  static const IconData blurLinear = IconData(
    0xe3a3,
    fontFamily: AppIcons.fontFamily,
  ); // blur_linear
  static const IconData call = IconData(0xe0b0, fontFamily: AppIcons.fontFamily); // call
  static const IconData fastForward = IconData(
    0xe01f,
    fontFamily: AppIcons.fontFamily,
  ); // fast_forward
  static const IconData joinInner = IconData(0xeaf4, fontFamily: AppIcons.fontFamily); // join_inner
  static const IconData volumeDown = IconData(
    0xe04d,
    fontFamily: AppIcons.fontFamily,
  ); // volume_down
}
