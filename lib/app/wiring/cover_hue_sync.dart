import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/cover_hue.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/providers.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/providers.dart';
import '../theme_settings.dart';

/// The cover size the Tonal theme reads its hue from. The mini player asks for the same size, so
/// the cover usually comes from the shared cache.
const int coverHueArtworkPx = 144;

/// Straight RGBA bytes of a cover, small (about 32 px wide); null when it can't be decoded.
/// Tests override it, because decoding an image needs the real engine's time.
final coverPixelsProvider = Provider<Future<Uint8List?> Function(Uint8List cover)>(
  (ref) => decodeCoverPixels,
);

const int _sampleWidth = 32;

Future<Uint8List?> decodeCoverPixels(Uint8List cover) async {
  try {
    final codec = await ui.instantiateImageCodec(cover, targetWidth: _sampleWidth);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
    frame.image.dispose();
    codec.dispose();
    return data?.buffer.asUint8List();
  } on Exception {
    return null;
  }
}

/// Makes the Tonal theme follow the playing song's cover (Settings › Look › Colour source
/// "Album art"): the hue the cover is mostly made of, or the hue of its default cover when it has
/// no picture or no colour. Calls [ThemeSettingsNotifier.setTonalHue]; the notifier only uses it
/// while the colour source is Album art. Read once by the main shell.
class CoverHueSync {
  CoverHueSync(this._ref);

  final Ref _ref;
  int? _latestSongId;

  Future<void> follow(int? songId) async {
    if (songId == null) return;
    _latestSongId = songId;
    final rows = await _ref.read(libraryRepositoryProvider).songsByIds([songId]);
    if (rows.isEmpty) return;
    final cover = await _ref
        .read(artworkCacheProvider)
        .load(rows.single.mediaStoreId, coverHueArtworkPx);
    final pixels = cover == null ? null : await _ref.read(coverPixelsProvider)(cover);
    final hue = (pixels == null ? null : dominantHueOfRgba(pixels)) ?? defaultCoverHue('$songId');
    // The song changed again while the cover loaded: that one sets the hue.
    if (!_ref.mounted || _latestSongId != songId) return;
    _ref.read(themeSettingsProvider.notifier).setTonalHue(hue);
  }
}

final coverHueSyncProvider = Provider<CoverHueSync>((ref) {
  final sync = CoverHueSync(ref);
  final player = ref.read(playerServiceProvider);
  final subscription = player.states
      .map((state) => state.currentSongId)
      .distinct()
      .listen((songId) => unawaited(sync.follow(songId)));
  ref.onDispose(subscription.cancel);
  unawaited(sync.follow(player.state.currentSongId));
  return sync;
});
