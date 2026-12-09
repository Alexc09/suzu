import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

enum RepeatMode { off, all, one }

/// What the player is doing now. Sent on every change and every 500 ms while playing.
@immutable
class PlayerState {
  const PlayerState({
    required this.isPlaying,
    required this.currentIndex,
    this.currentSongId,
    required this.positionMs,
    this.positionAtUs,
    required this.durationMs,
    required this.bufferedMs,
    required this.repeatMode,
    required this.queueSongIds,
    this.errorMessage,
  });

  /// The state of a player with an empty queue.
  static const PlayerState empty = PlayerState(
    isPlaying: false,
    currentIndex: noIndex,
    positionMs: 0,
    durationMs: 0,
    bufferedMs: 0,
    repeatMode: RepeatMode.off,
    queueSongIds: <int>[],
  );

  /// [currentIndex] when the queue is empty.
  static const int noIndex = -1;

  final bool isPlaying;
  final int currentIndex;
  final int? currentSongId;
  final int positionMs;

  /// When [positionMs] was read, in microseconds of the monotonic clock of `Timeline.now` and the
  /// frame times; null when not known (then it is as old as the state).
  final int? positionAtUs;
  final int durationMs;
  final int bufferedMs;
  final RepeatMode repeatMode;

  /// Our song ids, in queue order.
  final List<int> queueSongIds;
  final String? errorMessage;

  bool get hasQueue => queueSongIds.isNotEmpty;

  PlayerState copyWith({
    bool? isPlaying,
    int? currentIndex,
    int? Function()? currentSongId,
    int? positionMs,
    int? Function()? positionAtUs,
    int? durationMs,
    int? bufferedMs,
    RepeatMode? repeatMode,
    List<int>? queueSongIds,
    String? Function()? errorMessage,
  }) => PlayerState(
    isPlaying: isPlaying ?? this.isPlaying,
    currentIndex: currentIndex ?? this.currentIndex,
    currentSongId: currentSongId == null ? this.currentSongId : currentSongId(),
    positionMs: positionMs ?? this.positionMs,
    positionAtUs: positionAtUs == null ? this.positionAtUs : positionAtUs(),
    durationMs: durationMs ?? this.durationMs,
    bufferedMs: bufferedMs ?? this.bufferedMs,
    repeatMode: repeatMode ?? this.repeatMode,
    queueSongIds: queueSongIds ?? this.queueSongIds,
    errorMessage: errorMessage == null ? this.errorMessage : errorMessage(),
  );

  @override
  bool operator ==(Object other) =>
      other is PlayerState &&
      other.isPlaying == isPlaying &&
      other.currentIndex == currentIndex &&
      other.currentSongId == currentSongId &&
      other.positionMs == positionMs &&
      other.positionAtUs == positionAtUs &&
      other.durationMs == durationMs &&
      other.bufferedMs == bufferedMs &&
      other.repeatMode == repeatMode &&
      const ListEquality<int>().equals(other.queueSongIds, queueSongIds) &&
      other.errorMessage == errorMessage;

  @override
  int get hashCode => Object.hash(
    isPlaying,
    currentIndex,
    currentSongId,
    positionMs,
    positionAtUs,
    durationMs,
    bufferedMs,
    repeatMode,
    const ListEquality<int>().hash(queueSongIds),
    errorMessage,
  );

  @override
  String toString() =>
      'PlayerState(playing: $isPlaying, index: $currentIndex, song: $currentSongId, '
      '$positionMs/$durationMs ms, repeat: ${repeatMode.name}, '
      'queue: ${queueSongIds.length}${errorMessage == null ? '' : ', error: $errorMessage'})';
}
