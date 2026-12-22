import 'dart:async';

import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/list_source.dart';
import '../../features/player_bar/player_bar.dart';
import '../../features/search/search_block_words.dart';
import '../../platform/models.dart';
import '../../platform/providers.dart';
import 'app_navigation.dart';

/// When the playback service replaces the queue itself (the home-screen widget's "Shuffle all"
/// or anything started from Android Auto), the app's "Playing from", shuffle and queue page
/// follow: [PlayerController.adoptServiceShuffleAll] and [PlayerController.adoptServiceList].
class ServiceQueueSync {
  ServiceQueueSync(this._ref);

  final Ref _ref;

  /// A change made while the app was not running, taken at start-up. Used only while the player
  /// still holds that queue: another list may have been played since (from the car, say).
  Future<void> adoptWaiting() async {
    final change = await _ref.read(playerServiceProvider).takeQueueChange();
    if (change == null) return;
    // After Android ended the app, its queue comes back first.
    await _ref.read(playerControllerProvider.notifier).restored;
    final queue = (await _ref.read(playerServiceProvider).getState()).queueSongIds;
    if (_isFrom(queue, change.songIds)) await adopt(change);
  }

  /// Whether [queue] is [songIds], or what a saved queue has left of them: songs that are gone from
  /// the phone do not come back.
  static bool _isFrom(List<int> queue, List<int> songIds) {
    var found = 0;
    for (final songId in songIds) {
      if (found < queue.length && queue[found] == songId) found++;
    }
    return queue.isNotEmpty && found == queue.length;
  }

  Future<void> adopt(ServiceQueueChange change) async {
    final key = _ref.read(rootNavigatorKeyProvider);
    // The app is not on screen yet: it takes the change again when it starts.
    if (key.currentContext == null) return;
    final l10n = appL10nOf(key);
    final controller = _ref.read(playerControllerProvider.notifier);
    final list = change.list;
    if (list == null) {
      await controller.adoptServiceShuffleAll(listName: l10n.shuffleScopeWholeLibrary);
    } else {
      controller.adoptServiceList(
        change.songIds,
        listName: _nameOf(list, l10n),
        source: list.source,
        listId: list.id,
      );
    }
  }

  /// The name the same list has when it is started in the app.
  static String _nameOf(ServiceQueueList list, AppLocalizations l10n) {
    final name = list.name ?? '';
    return switch (list.source) {
      ListSource.favourites => l10n.playlistsFavourites,
      ListSource.recentlyPlayed => l10n.homeRecentlyPlayed,
      ListSource.search => l10n.searchPlayingFrom(name, const []),
      ListSource.folder when name.isEmpty => l10n.libraryMusicRoot,
      ListSource.artist when name.isEmpty => l10n.unknownArtist,
      _ => name,
    };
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
