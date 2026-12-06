import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'key_value_settings.dart';
import 'settings_providers.dart';

/// Remembers the playlist the Now playing Add button puts songs in. Nothing saved means
/// Favourites.
class NowPlayingAddTargetStore {
  NowPlayingAddTargetStore(this._settings);

  final KeyValueSettings _settings;

  static const String key = 'nowPlaying.addPlaylistId';

  Future<int?> read() async {
    final saved = await _settings.read(key);
    return saved is int ? saved : null;
  }

  /// [playlistId] null means Favourites: the key is removed.
  Future<void> save(int? playlistId) => _settings.write(key, playlistId);
}

final nowPlayingAddTargetStoreProvider = Provider<NowPlayingAddTargetStore>(
  (ref) => NowPlayingAddTargetStore(ref.watch(keyValueSettingsProvider)),
);
