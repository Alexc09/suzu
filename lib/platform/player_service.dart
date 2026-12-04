import 'models.dart';

/// The player and its queue, which live in the Kotlin playback service.
///
/// Shuffle is not here on purpose: the shuffled order is worked out in Dart
/// and sent with [setQueue].
abstract interface class PlayerService {
  /// The latest state ([PlayerState.empty] until the first update).
  PlayerState get state;

  /// Every new state: on each change, and every 500 ms while playing.
  Stream<PlayerState> get states;

  /// A song finished or was skipped, for play stats.
  Stream<SongPlayEvent> get playEvents;

  /// Replaces the queue. An empty [items] list clears it and stops.
  Future<void> setQueue(
    List<QueueItem> items, {
    int startIndex = 0,
    int startPositionMs = 0,
    bool playWhenReady = true,
  });

  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(int positionMs);

  /// Next song; does nothing on the last song unless repeat is [RepeatMode.all].
  Future<void> skipToNext();

  /// Previous song, or the start of this song when more than 3 s in.
  Future<void> skipToPrevious();
  Future<void> skipToIndex(int index);

  /// Inserts right after the current song.
  Future<void> insertNext(List<QueueItem> items);
  Future<void> append(List<QueueItem> items);
  Future<void> moveItem(int from, int to);
  Future<void> removeItem(int index);
  Future<void> setRepeatMode(RepeatMode mode);

  /// Asks the player for its state now (also updates [state]).
  Future<PlayerState> getState();

  void dispose();
}
