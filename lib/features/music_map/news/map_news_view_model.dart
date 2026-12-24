import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/music_map/map_kind.dart';
import '../../../data/settings/settings_providers.dart';

/// How far the card "New in your town" is, while the map is open.
enum MapNews {
  /// The user has not seen it: the map opened in a neighbourhood or with a walk, or the card is
  /// further down.
  waiting,
  seen,

  /// It does not come back.
  over,
}

/// Starts anew with each opening of the map. Which styles are new is `MusicMap.newParts`.
final mapNewsProvider = NotifierProvider.autoDispose<MapNewsViewModel, MapNews>(
  MapNewsViewModel.new,
);

class MapNewsViewModel extends Notifier<MapNews> {
  @override
  MapNews build() => MapNews.waiting;

  /// The card with [parts] is on the screen: they are not new at the next opening.
  void show(List<MapKind> parts) {
    if (state != MapNews.waiting) return;
    state = MapNews.seen;
    unawaited(_save(parts));
  }

  /// OK.
  void close(List<MapKind> parts) {
    show(parts);
    moveOn();
  }

  /// The user does something else on the map. A card that was not seen stays for later.
  void moveOn() {
    if (state == MapNews.seen) state = MapNews.over;
  }

  /// When it can't be saved, the card may show again at another opening.
  Future<void> _save(List<MapKind> parts) async {
    final store = ref.read(mapPartsStoreProvider);
    try {
      await store.addSeen(parts);
    } on Object catch (error) {
      debugPrint('Music map: could not save its new parts as seen: $error');
    }
  }
}
