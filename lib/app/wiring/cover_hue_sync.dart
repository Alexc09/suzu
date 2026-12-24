import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/cover_hue.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/providers.dart';
import '../../features/player_bar/player_controller.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/providers.dart';
import '../theme_settings.dart';

/// The cover size the theme's hue is read from. The mini player asks for the same size, so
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

/// The song whose cover gave the theme's hue; null until one did. It changes just after the hue.
class CoverHueSong extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int songId) => state = songId;
}

final coverHueSongProvider = NotifierProvider<CoverHueSong, int?>(CoverHueSong.new);

/// Tells the theme the playing song's cover hue: the hue the cover is mostly made of,
/// none when the cover has no colour, or the hue of its default cover when it has no picture.
/// Follows the cover too: Edit tags can change it while the song plays. Read once by the main shell.
class CoverHueSync {
  CoverHueSync(this._ref);

  final Ref _ref;
  int? _latestSongId;
  ({int songId, ArtworkRequest artwork})? _followed;
  ProviderSubscription<AsyncValue<Uint8List?>>? _coverFollow;
  int _coversSeen = 0;
  Timer? _longestWait;

  /// After this time without an answer the widgets get the theme's own colours, so none waits for ever.
  static const longestWait = Duration(seconds: 10);

  /// Follows the song that plays when the app starts. The player tells of it only once the app is
  /// connected to the playback service and the last queue is back; without a song nothing is waited for.
  Future<void> start() async {
    _longestWait = Timer(longestWait, _stopWaiting);
    await _ref.read(playerControllerProvider.notifier).restored;
    if (!_ref.mounted) return;
    final songId = _ref.read(playerServiceProvider).state.currentSongId;
    if (songId == null) {
      _stopWaiting();
    } else {
      await follow(songId);
    }
  }

  void _stopWaiting() {
    _longestWait?.cancel();
    _ref.read(themeSettingsProvider.notifier).stopWaitingForCoverHue();
  }

  Future<void> follow(int? songId) async {
    if (songId == null) return;
    _latestSongId = songId;
    final rows = await _ref.read(libraryRepositoryProvider).songsByIds([songId]);
    // The song changed again while its row loaded: that one sets the hue.
    if (!_ref.mounted || _latestSongId != songId) return;
    if (rows.isEmpty) return _stopWaiting();
    final artwork = (mediaStoreId: rows.single.mediaStoreId, sizePx: coverHueArtworkPx);
    if (_followed == (songId: songId, artwork: artwork)) return;
    _followed = (songId: songId, artwork: artwork);
    _coverFollow?.close();
    // Through the container: nobody listens to coverHueSyncProvider itself, so a listener of its own
    // is paused.
    _coverFollow = _ref.container.listen(artworkProvider(artwork), (_, cover) {
      // A cover that can't be loaded counts as none.
      if (cover.isLoading && !cover.hasError) return;
      unawaited(_showHue(songId, cover.value));
    }, fireImmediately: true);
  }

  Future<void> _showHue(int songId, Uint8List? cover) async {
    final seen = ++_coversSeen;
    final pixels = cover == null ? null : await _ref.read(coverPixelsProvider)(cover);
    final hue = pixels == null ? defaultCoverHue('$songId') : dominantHueOfRgba(pixels);
    // The song or its cover changed again while this one was decoded.
    if (!_ref.mounted || seen != _coversSeen || _latestSongId != songId) return;
    _longestWait?.cancel();
    _ref.read(themeSettingsProvider.notifier).setCoverHue(hue);
    _ref.read(coverHueSongProvider.notifier).set(songId);
  }

  void dispose() {
    _longestWait?.cancel();
    _coverFollow?.close();
  }
}

final coverHueSyncProvider = Provider<CoverHueSync>((ref) {
  final sync = CoverHueSync(ref);
  final player = ref.read(playerServiceProvider);
  final subscription = player.states
      .map((state) => state.currentSongId)
      .distinct()
      .listen((songId) => unawaited(sync.follow(songId)));
  // Android can give the playing song another MediaStore id, under which its cover is asked for.
  final songsChanged = ref
      .read(libraryRepositoryProvider)
      .watchSongsChanged()
      .listen((_) => unawaited(sync.follow(player.state.currentSongId)));
  ref.onDispose(() {
    unawaited(subscription.cancel());
    unawaited(songsChanged.cancel());
    sync.dispose();
  });
  unawaited(sync.start());
  return sync;
});
