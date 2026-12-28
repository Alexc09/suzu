import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/current_then_changes.dart';
import '../../core/format/artist_name.dart';
import '../../data/database/app_database.dart';
import '../../data/database/reload_on_table_updates.dart';
import '../../data/providers.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/models.dart';
import '../../platform/player_service.dart';
import '../../platform/providers.dart';
import 'desk_scene.dart';
import 'desk_song_place.dart';

/// The hue of the playing song's cover, filled in by the app. Null for a cover without a colour.
final deskCoverHueProvider = Provider<double?>((ref) => null);

/// Not followed while the app is in the background: the player tells its position twice a second
/// there too, for hours. Back in front it starts with the state of that moment.
final deskPlayerStateProvider = StreamProvider.autoDispose<PlayerState>((ref) {
  final player = ref.watch(playerServiceProvider);
  final states = StreamController<PlayerState>();
  StreamSubscription<PlayerState>? following;
  void followInFront() {
    if (SchedulerBinding.instance.framesEnabled) {
      following ??= currentThenChanges(
        () => player.state,
        player.states,
      ).listen(states.add, onError: states.addError);
    } else {
      following?.cancel();
      following = null;
    }
  }

  final lifecycle = AppLifecycleListener(onStateChange: (_) => followInFront());
  followInFront();
  ref.onDispose(() {
    lifecycle.dispose();
    following?.cancel();
    states.close();
  });
  return states.stream;
});

/// The player itself is asked before the stream's first value, so that the page opens complete.
PlayerState _stateOf(Ref ref, AsyncValue<PlayerState> state) =>
    state.value ?? ref.read(playerServiceProvider).state;

final deskIsPlayingProvider = Provider.autoDispose<bool>(
  (ref) => _stateOf(ref, ref.watch(deskPlayerStateProvider)).isPlaying,
);

/// Null when the queue is empty.
final _songIdProvider = Provider.autoDispose<int?>(
  (ref) => _stateOf(ref, ref.watch(deskPlayerStateProvider)).currentSongId,
);

/// The length the Library shows. The player's own can be a few ms shorter, and it learns that of some
/// files only near their end.
final _libraryLengthMsProvider = Provider.autoDispose<int>((ref) {
  final songId = ref.watch(_songIdProvider);
  if (songId == null) return 0;
  return ref.watch(_songRowProvider(songId).select((song) => song.value?.durationMs)) ?? 0;
});

/// Follows the player in whole seconds, so that a scene has something new at most once a second.
final deskSongPlaceProvider = Provider.autoDispose<DeskSongPlace>((ref) {
  final player = ref.watch(playerServiceProvider);
  final place = DeskSongPlace(jump: (position) => player.seekTo(position.inMilliseconds));
  void show() {
    final state = player.state;
    final libraryMs = ref.read(_libraryLengthMsProvider);
    final lengthMs = libraryMs > 0 ? libraryMs : state.durationMs;
    final isAtEnd = state.durationMs > 0 && state.positionMs >= state.durationMs;
    place.follow(
      state.currentSongId,
      DeskProgress(
        Duration(
          seconds: (isAtEnd ? lengthMs : state.positionMs) ~/ Duration.millisecondsPerSecond,
        ),
        Duration(milliseconds: lengthMs),
      ),
    );
  }

  ref
    ..listen(deskPlayerStateProvider, (_, _) => show())
    ..listen(_libraryLengthMsProvider, (_, _) => show())
    ..onDispose(place.dispose);
  show();
  return place;
});

/// What a scene shows of [deskSongPlaceProvider].
final deskProgressProvider = Provider.autoDispose<ValueListenable<DeskProgress>>(
  (ref) => ref.watch(deskSongPlaceProvider).progress,
);

/// What a scene shows of the song itself.
@immutable
class DeskSong {
  const DeskSong({required this.title, required this.artist, required this.coverBytes});

  /// Nothing has played since the page was opened, or the song is no longer in the library.
  static const none = DeskSong(title: '', artist: '', coverBytes: null);

  final String title;
  final String artist;
  final Uint8List? coverBytes;

  @override
  bool operator ==(Object other) =>
      other is DeskSong &&
      other.title == title &&
      other.artist == artist &&
      identical(other.coverBytes, coverBytes);

  @override
  int get hashCode => Object.hash(title, artist, identityHashCode(coverBytes));
}

/// Now playing's size, so that its cover is in the cache already.
const int _coverPx = 1024;

final _songRowProvider = FutureProvider.autoDispose.family<Song?, int>((ref, songId) async {
  final db = ref.watch(databaseProvider);
  reloadOnTableUpdates(ref, db, [db.songs]);
  final rows = await ref.read(libraryRepositoryProvider).songsByIds([songId]);
  return rows.firstOrNull;
});

/// The song on the desk. The last one stays until the new one's words and cover are both there, so
/// that a change shows no gap, and also when the queue is emptied.
final deskSongProvider = NotifierProvider.autoDispose<DeskSongNotifier, DeskSong>(
  DeskSongNotifier.new,
);

class DeskSongNotifier extends Notifier<DeskSong> {
  @override
  DeskSong build() {
    final last = stateOrNull ?? DeskSong.none;
    final songId = ref.watch(_songIdProvider);
    if (songId == null) return last;
    final row = ref.watch(_songRowProvider(songId));
    if (!row.hasValue) return row.hasError ? DeskSong.none : last;
    final song = row.value;
    if (song == null) return DeskSong.none;
    final cover = ref.watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: _coverPx)));
    // A cover that can't be loaded counts as none.
    if (!cover.hasValue && !cover.hasError) return last;
    return DeskSong(
      title: song.title,
      artist: shownArtist(song.artist, ''),
      coverBytes: cover.value,
    );
  }
}

final deskPlayerProvider = Provider<DeskPlayer>(
  (ref) => DeskPlayer(ref.watch(playerServiceProvider)),
);

/// What the desk's three buttons do.
class DeskPlayer {
  const DeskPlayer(this._player);

  final PlayerService _player;

  Future<void> playPause() => _player.state.isPlaying ? _player.pause() : _player.play();

  Future<void> next() => _player.skipToNext();

  /// Restarts the song when more than 3 s in, else the song before (the player's rule).
  Future<void> previous() => _player.skipToPrevious();
}
