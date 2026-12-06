import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/settings/key_value_settings.dart';
import '../../../data/settings/settings_providers.dart';

/// How the Now playing page looks (design `STYLES`, tonal-nowplaying.js:7).
enum NowPlayingStyle {
  /// The big square cover above the title (the default).
  bigCover,

  /// The cover blurred huge behind light text, with a smaller cover on top.
  blurredCover,

  /// Text only: no cover, a big title.
  minimal,

  /// The page opens on the lyrics, with a small cover and a compact player at the bottom.
  lyricsFirst,
}

/// Keeps the chosen [NowPlayingStyle] across restarts, in the app's settings file.
class NowPlayingStyleStore {
  NowPlayingStyleStore(this._settings);

  final KeyValueSettings _settings;

  static const String key = 'nowPlaying.style';

  /// The saved style, or null when none is saved or the value is unknown.
  Future<NowPlayingStyle?> read() async {
    final saved = await _settings.read(key);
    for (final style in NowPlayingStyle.values) {
      if (style.name == saved) return style;
    }
    return null;
  }

  Future<void> save(NowPlayingStyle style) => _settings.write(key, style.name);
}

final nowPlayingStyleStoreProvider = Provider<NowPlayingStyleStore>(
  (ref) => NowPlayingStyleStore(ref.watch(keyValueSettingsProvider)),
);

/// The chosen Now playing style. Starts as [NowPlayingStyle.bigCover] and switches to the saved
/// one as soon as the settings file is read. Settings › Look can show and change it too.
class NowPlayingStyleController extends Notifier<NowPlayingStyle> {
  bool _isChangedByUser = false;

  @override
  NowPlayingStyle build() {
    unawaited(_restore());
    return NowPlayingStyle.bigCover;
  }

  Future<void> _restore() async {
    final saved = await ref.read(nowPlayingStyleStoreProvider).read();
    // A pick made while the file was read wins over the saved value.
    if (!ref.mounted || _isChangedByUser || saved == null) return;
    state = saved;
  }

  Future<void> choose(NowPlayingStyle style) async {
    _isChangedByUser = true;
    state = style;
    await ref.read(nowPlayingStyleStoreProvider).save(style);
  }
}

final nowPlayingStyleProvider = NotifierProvider<NowPlayingStyleController, NowPlayingStyle>(
  NowPlayingStyleController.new,
);
