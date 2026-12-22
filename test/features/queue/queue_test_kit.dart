import 'package:flutter/widgets.dart' show BuildContext;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:music_player/core/shuffle/shuffle_choice.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/features/player_bar/player_controller.dart';
import 'package:music_player/features/queue/queue_host.dart';
import 'package:music_player/platform/fake_player_service.dart';

import '../player_bar/player_test_kit.dart';

/// The Queue seam over the real [PlayerController], as the app wires it. Notes each call.
class ControllerQueueHost implements QueueHost {
  ControllerQueueHost(this._controller);

  final PlayerController _controller;
  final List<String> calls = [];

  /// The app opens the Shuffle sheet here; the sheet has its own tests.
  @override
  Future<void> chooseShuffle(BuildContext context) async => calls.add('chooseShuffle');

  /// The app plays the whole library shuffled here, as [PlayerController.shuffleWholeLibrary].
  @override
  Future<void> shuffleWholeLibrary(BuildContext context) {
    calls.add('shuffleWholeLibrary');
    return _controller.shuffleWholeLibrary(listName: 'Whole library', kind: ShuffleKind.random);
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
  bool isSongPlayingError(Object error) => error is SongIsPlayingException;

  @override
  Future<void> moveSong(
    QueuedSong song, {
    required List<QueuedSong> above,
    required List<QueuedSong> below,
  }) => _controller.moveSong(song, above: above, below: below);

  @override
  Future<QueueUndo> removeAt(int queueIndex) {
    calls.add('removeAt($queueIndex)');
    return _controller.removeAt(queueIndex);
  }

  @override
  Future<(int count, QueueUndo undo)> clearAddedByYou() {
    calls.add('clearAddedByYou');
    return _controller.clearAddedByYou();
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
      shuffleKind: session.shuffleKind,
      playNextCopies: session.playNextCopies,
      addedToEndCopies: session.addedToEndCopies,
    );
  }),
  if (pageSize != null)
    tuningProvider.overrideWithValue(Tuning(queue: QueueTuning(pageSize: pageSize))),
  aiEnabledProvider.overrideWithValue(isAiOn),
];

/// A [PlayerHarness] with the queue wired to it.
Future<PlayerHarness> startQueueHarness({
  int songCount = 10,
  int? pageSize,
  bool isAiOn = true,
  FakePlayerService Function(PeriodicTimerFactory periodicTimer)? player,
}) => PlayerHarness.start(
  songCount: songCount,
  player: player,
  overrides: queueOverrides(pageSize: pageSize, isAiOn: isAiOn),
);

extension QueueHarness on PlayerHarness {
  ControllerQueueHost get host => container.read(queueHostProvider) as ControllerQueueHost;
}
