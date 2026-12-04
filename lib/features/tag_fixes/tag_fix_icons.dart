import 'package:flutter/widgets.dart';
import 'package:music_player/core/theme/app_icons.dart';

/// Material Symbols glyphs the tag-fix sheets need that `AppIcons` lacks.
/// They belong in `lib/core/theme/app_icons.dart`; the screen report asks
/// for that move. Codepoints checked against the bundled font's cmap.
abstract final class TagFixIcons {
  static const IconData radioButtonChecked = IconData(
    0xe837,
    fontFamily: AppIcons.fontFamily,
  );
  static const IconData radioButtonUnchecked = IconData(
    0xe836,
    fontFamily: AppIcons.fontFamily,
  );
  static const IconData checkBoxOutlineBlank = IconData(
    0xe835,
    fontFamily: AppIcons.fontFamily,
  );
  static const IconData musicOff = IconData(
    0xe440,
    fontFamily: AppIcons.fontFamily,
  );
}
