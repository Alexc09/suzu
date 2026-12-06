import 'package:flutter/widgets.dart';

import '../../core/theme/app_icons.dart';

/// Cover icons the tag editor needs that AppIcons lacks (same font; codepoints checked in the
/// bundled MaterialSymbolsRounded-Variable.ttf). Move them to AppIcons when lib/core next
/// changes.
abstract final class TagEditorIcons {
  static const IconData image = IconData(0xe3f4, fontFamily: AppIcons.fontFamily); // image
  static const IconData addPhotoAlternate = IconData(
    0xe43e,
    fontFamily: AppIcons.fontFamily,
  ); // add_photo_alternate
  static const IconData hideImage = IconData(0xf022, fontFamily: AppIcons.fontFamily); // hide_image
}
