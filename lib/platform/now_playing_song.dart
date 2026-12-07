import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// The song that plays now and whether it is playing (not paused).
final nowPlayingSongProvider = StreamProvider<({int? songId, bool isPlaying})>((ref) {
  final player = ref.watch(playerServiceProvider);
  final initial = player.state;
  return Stream.value((
    songId: initial.currentSongId,
    isPlaying: initial.isPlaying,
  )).followedBy(player.states.map((s) => (songId: s.currentSongId, isPlaying: s.isPlaying)));
});

extension<T> on Stream<T> {
  Stream<T> followedBy(Stream<T> next) async* {
    yield* this;
    yield* next;
  }
}
