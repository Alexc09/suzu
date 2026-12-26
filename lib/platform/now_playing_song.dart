import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/current_then_changes.dart';
import 'providers.dart';

/// The song that plays now and whether it is playing (not paused).
final nowPlayingSongProvider = StreamProvider<({int? songId, bool isPlaying})>((ref) {
  final player = ref.watch(playerServiceProvider);
  return currentThenChanges(
    () => player.state,
    player.states,
  ).map((s) => (songId: s.currentSongId, isPlaying: s.isPlaying));
});
