import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the app takes colours from the cover of the song playing (Settings › Look › "Colours
/// follow the song"). `lib/app` overrides it with the saved app setting; the default (on) matches
/// the app's first-start setting.
final coloursFollowSongProvider = Provider<bool>((ref) => true);

/// The hue the app takes from the cover now; null uses the theme's own colours. `lib/app` overrides
/// it.
final coverHueProvider = Provider<double?>((ref) => null);
