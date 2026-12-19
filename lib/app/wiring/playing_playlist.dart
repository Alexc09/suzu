import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/list_source.dart';
import '../../data/smart_playlist_providers.dart';
import '../../features/now_playing/opening/now_playing_route.dart';
import '../../features/player_bar/player_bar.dart';
import '../../features/playlists/playlist_name_sheet.dart' show playlistNamesProvider;
import '../../features/playlists/playlist_routes.dart';
import '../shell/main_tab.dart';
import 'app_navigation.dart';

/// The playlist, smart playlist or Favourites that the player plays from, with its name now. Null
/// for any other list, and for a playlist that was deleted. Smart playlists are hidden while the
/// AI features are off, so they count as gone then.
final playingPlaylistProvider = Provider<({PlaylistPlace place, String name})?>((ref) {
  final (source, listId, listName) = ref.watch(
    playerControllerProvider.select((s) => (s.source, s.listId, s.listName)),
  );
  if (listName == null) return null;
  final Iterable<({int id, String name})> playlists;
  switch (source) {
    case ListSource.favourites:
      return (place: favouritesPlace, name: listName);
    case ListSource.playlist:
      playlists = ref.watch(playlistNamesProvider).value ?? const [];
    case ListSource.smartPlaylist when ref.watch(aiEnabledProvider):
      playlists = [
        for (final playlist in ref.watch(smartPlaylistsProvider).value ?? const <SmartPlaylist>[])
          (id: playlist.id, name: playlist.name),
      ];
    default:
      return null;
  }
  // A session saved before ids were kept: no two playlists have the same name.
  bool isPlaying(({int id, String name}) playlist) => listId == null
      ? playlistNameKey(playlist.name) == playlistNameKey(listName)
      : playlist.id == listId;
  final playing = playlists.where(isPlaying).firstOrNull;
  return playing == null ? null : (place: (source: source, id: playing.id), name: playing.name);
});

/// Keeps "Playing from" in step with a playlist that is renamed while it plays. Read once by the
/// main shell.
final playingPlaylistNameSyncProvider = Provider<void>((ref) {
  ref.listen(playingPlaylistProvider, (_, playing) {
    final id = playing?.place.id;
    if (playing == null || id == null) return;
    // After this round of rebuilds: the session is what playingPlaylistProvider is built from.
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      ref
          .read(playerControllerProvider.notifier)
          .followPlaylist(playing.place.source, listId: id, listName: playing.name);
    });
  });
});

/// Closes Now playing ([context]'s page) and shows the page of the playlist it plays from, as if
/// opened from the Playlists tab. If the page under the player is that one already, only closes.
void openPlayingPlaylist(Ref ref, BuildContext context) {
  final place = ref.read(playingPlaylistProvider)?.place;
  // Deleted, or the player is closing already.
  if (place == null || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
  _showInTabs(ref, place);
  Navigator.of(context)
    ..pop()
    // Pages the player was opened over (from its notification) would hide the playlist. One that
    // asks before it closes, like the tag editor with changes, stays.
    ..popUntil((route) => route.isFirst || _asksBeforeClosing(route));
}

/// A second Now playing (opened by the notification over the first) with its lyrics open also
/// takes Back for itself, but has nothing to ask.
bool _asksBeforeClosing(Route<void> route) =>
    route is! NowPlayingRoute && route.popDisposition == RoutePopDisposition.doNotPop;

void _showInTabs(Ref ref, PlaylistPlace place) {
  final navigators = ref.read(tabNavigatorKeysProvider);
  bool isOnTop(MainTab tab) => _topPlaceOf(navigators[tab]!.currentState!) == place;
  if (isOnTop(ref.read(currentTabProvider))) return;
  if (!isOnTop(MainTab.playlists)) {
    navigators[MainTab.playlists]!.currentState!
      ..popUntil((route) => route.isFirst)
      ..push(playlistRoute(place));
  }
  ref.read(currentTabProvider.notifier).select(MainTab.playlists);
}

PlaylistPlace? _topPlaceOf(NavigatorState navigator) {
  PlaylistPlace? place;
  // Stops at the first route it is asked about, the top one, so nothing closes.
  navigator.popUntil((route) {
    place = playlistPlaceOf(route);
    return true;
  });
  return place;
}
