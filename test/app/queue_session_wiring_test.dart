import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/player_wiring.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/queue/queue_host.dart';

class _FixedPlayer extends PlayerController {
  @override
  PlaybackSession build() => const PlaybackSession(
    listName: 'Rainy Day Mix',
    playNextCopies: {(songId: 3, copy: 1)},
    addedToEndCopies: {(songId: 7, copy: 0), (songId: 8, copy: 0)},
  );
}

void main() {
  test('the Queue page gets both kinds of "Added by you" songs from the player', () {
    final container = ProviderContainer(
      overrides: [playerControllerProvider.overrideWith(_FixedPlayer.new), ...playerOverrides()],
    );
    addTearDown(container.dispose);

    final session = container.read(queueSessionProvider);

    expect(session.playNextCopies, {(songId: 3, copy: 1)});
    expect(session.addedToEndCopies, {(songId: 7, copy: 0), (songId: 8, copy: 0)});
  });
}
