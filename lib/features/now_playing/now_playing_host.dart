import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/enums.dart';

/// What Now playing shows about the queue beyond the player: the list it plays from and
/// whether smart shuffle is on. The app fills it from the player bar's `PlaybackSession`.
@immutable
class NowPlayingSession {
  const NowPlayingSession({this.listName, this.isShuffleOn = false});

  final String? listName;
  final bool isShuffleOn;

  @override
  bool operator ==(Object other) =>
      other is NowPlayingSession &&
      other.listName == listName &&
      other.isShuffleOn == isShuffleOn;

  @override
  int get hashCode => Object.hash(listName, isShuffleOn);
}

/// What Now playing needs from other features, filled in by the app (an adapter over the player
/// bar's `PlayerController` and the Queue page). Features never import each other.
abstract interface class NowPlayingHost {
  Future<void> setShuffle(bool isOn);

  /// Puts [songIds] right after the current song, in order (More like this › Play these next).
  Future<void> playAllNext(List<int> songIds);

  void openQueue(BuildContext context);

  /// Song info › "Wrong?" on a tag row: opens the fix sheet for [field] of [songId].
  void openWrongTag(BuildContext context, int songId, LabelField field);
}

/// Fails loudly until the app wires the real host.
class UnwiredNowPlayingHost implements NowPlayingHost {
  const UnwiredNowPlayingHost();

  static Never _unwired() => throw StateError(
    'nowPlayingHostProvider is not wired: override it in lib/app.',
  );

  @override
  Future<void> setShuffle(bool isOn) async => _unwired();

  @override
  Future<void> playAllNext(List<int> songIds) async => _unwired();

  @override
  void openQueue(BuildContext context) => _unwired();

  @override
  void openWrongTag(BuildContext context, int songId, LabelField field) =>
      _unwired();
}

final nowPlayingHostProvider = Provider<NowPlayingHost>(
  (ref) => const UnwiredNowPlayingHost(),
);

/// The session; the app overrides it with one that follows the player bar's controller.
final nowPlayingSessionProvider = Provider<NowPlayingSession>(
  (ref) => const NowPlayingSession(),
);
