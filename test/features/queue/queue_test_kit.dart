import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/queue/queue_host.dart';

import '../player_bar/player_test_kit.dart';

/// The Queue seam over the real [PlayerController], as the app wires it. Notes each call.
class ControllerQueueHost implements QueueHost {
  ControllerQueueHost(this._controller);

  final PlayerController _controller;
  final List<String> calls = [];

  @override
  Future<void> setShuffle(bool isOn) {
    calls.add('setShuffle($isOn)');
    return _controller.setShuffle(isOn);
  }

  @override
  Future<QueueUndo> playNext(int songId) {
    calls.add('playNext($songId)');
    return _controller.playNext(songId);
  }

  @override
  Future<void> playAllNext(List<int> songIds) {
    calls.add('playAllNext($songIds)');
    return _controller.playAllNext(songIds);
  }

  @override
  Future<QueueUndo> removeAt(int queueIndex) {
    calls.add('removeAt($queueIndex)');
    return _controller.removeAt(queueIndex);
  }

  @override
  Future<void> shuffleWholeLibrary({required String listName}) {
    calls.add('shuffleWholeLibrary($listName)');
    return _controller.shuffleWholeLibrary(listName: listName);
  }
}

/// Wires the queue's host and session to the player bar's controller, with a [pageSize] for
/// Up next and the AI switch.
List<Override> queueOverrides({int? pageSize, bool isAiOn = true}) => [
  queueHostProvider.overrideWith(
    (ref) => ControllerQueueHost(ref.read(playerControllerProvider.notifier)),
  ),
  queueSessionProvider.overrideWith((ref) {
    final session = ref.watch(playerControllerProvider);
    return QueueSession(
      listName: session.listName,
      isShuffleOn: session.isShuffleOn,
      addedByYouSongIds: session.addedByYouSongIds,
    );
  }),
  if (pageSize != null)
    tuningProvider.overrideWithValue(
      Tuning(queue: QueueTuning(pageSize: pageSize)),
    ),
  aiEnabledProvider.overrideWithValue(isAiOn),
];

/// A [PlayerHarness] with the queue wired to it.
Future<PlayerHarness> startQueueHarness({
  int songCount = 10,
  int? pageSize,
  bool isAiOn = true,
}) => PlayerHarness.start(
  songCount: songCount,
  overrides: queueOverrides(pageSize: pageSize, isAiOn: isAiOn),
);

extension QueueHarness on PlayerHarness {
  ControllerQueueHost get host =>
      container.read(queueHostProvider) as ControllerQueueHost;
}
