import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/player_bar/player_bar.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// When the playback service replaces the queue itself (the home-screen widget's "Shuffle all"
/// or Android Auto's Library › Shuffle all), the app's "Playing from", shuffle and queue page
/// follow: [PlayerController.adoptServiceShuffleAll].
class ServiceQueueSync {
  ServiceQueueSync(this._ref);

  final Ref _ref;

  /// A change made while the app was not running, taken at start-up. Used only while the player
  /// still holds that queue: another list may have been played since (from the car, say).
  Future<void> adoptWaiting() async {
    final change = await _ref.read(playerServiceProvider).takeQueueChange();
    if (change == null) return;
    final queue = (await _ref.read(playerServiceProvider).getState()).queueSongIds;
    if (listEquals(queue, change.songIds)) await adopt(change);
  }

  /// Every service queue change is a Shuffle all of the whole library.
  Future<void> adopt(ServiceQueueChange change) async {
    final key = _ref.read(rootNavigatorKeyProvider);
    // The app is not on screen yet: it takes the change again when it starts.
    if (key.currentContext == null) return;
    final listName = appL10nOf(key).shuffleScopeWholeLibrary;
    await _ref.read(playerControllerProvider.notifier).adoptServiceShuffleAll(listName: listName);
  }
}

/// Starts the sync for the life of the main shell. Read once by the main shell.
final serviceQueueSyncProvider = Provider<ServiceQueueSync>((ref) {
  final sync = ServiceQueueSync(ref);
  final subscription = ref
      .read(playerServiceProvider)
      .queueChanges
      .listen((change) => unawaited(sync.adopt(change)));
  ref.onDispose(() => unawaited(subscription.cancel()));
  // After the first frame the app is on screen, so the wording is there.
  WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(sync.adoptWaiting()));
  return sync;
});
