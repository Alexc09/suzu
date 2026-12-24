import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/navigation/list_place.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/list_source.dart';
import '../../data/chords/known_progressions.dart';
import '../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../data/music_map/map_kind.dart';
import '../../data/music_map/map_saved_keys.dart';
import '../../data/smart_playlist_providers.dart';
import '../../features/library/library_providers.dart';
import '../../features/library/progression_songs_page.dart';
import '../../features/library/song_list_page.dart';
import '../../features/mixes/sound_mix_page.dart';
import '../../features/music_map/map_visit_request.dart';
import '../../features/music_map/page/music_map_route.dart';
import '../../features/player_bar/player_bar.dart';
import '../../features/playlists/playlist_name_sheet.dart' show playlistNamesProvider;
import '../../features/playlists/playlist_routes.dart';
import '../../features/styles/label_page.dart';
import '../../features/styles/styles_state.dart';
import '../shell/main_tab.dart';
import 'app_navigation.dart';
import 'now_playing_front.dart';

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

/// The chord progression that the player plays from. Null for any other list, for one that the user
/// deleted, and for an id that this version of the app does not know.
final playingProgressionProvider = Provider<KnownProgression?>((ref) {
  final (source, id) = ref.watch(playerControllerProvider.select((s) => (s.source, s.listKey)));
  if (source != ListSource.progression) return null;
  return ref
      .watch(allProgressionsProvider)
      .where((progression) => progression.name == id)
      .firstOrNull;
});

/// Keeps "Playing from" in step with a playlist, or a chord progression of the user, that is renamed
/// while it plays. Read once by the main shell.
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
  ref.listen(playingProgressionProvider, (_, playing) {
    final ownName = playing?.ownName;
    if (playing == null || ownName == null) return;
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      ref
          .read(playerControllerProvider.notifier)
          .followProgression(playing.name, listName: ownName);
    });
  });
});

/// The page "Playing from" opens: the tab it opens in, the place its route carries
/// ([PlaylistPlace] or [ListPlace]) and how to build that route.
typedef PlayingListPage = ({MainTab tab, Object place, Route<void> Function() route});

/// The page of the list the player plays from: a playlist, smart playlist or Favourites (in
/// Playlists), an album, artist, folder, chord progression, style, language, mood or instrument (in
/// Library), or a sound mix or a neighbourhood of the music map (on Home). Null for a list with no page of its own (Library, Search, Most played, a
/// file opened from another app) and for one that is gone. Labels, mixes and the map need the AI
/// features. Whether a neighbourhood has songs now is not asked: that would load the map for a name.
final playingListPageProvider = Provider<PlayingListPage?>((ref) {
  final playlist = ref.watch(playingPlaylistProvider);
  if (playlist != null) {
    return (
      tab: MainTab.playlists,
      place: playlist.place,
      route: () => playlistRoute(playlist.place),
    );
  }
  final (source, listId, listKey, listName) = ref.watch(
    playerControllerProvider.select((s) => (s.source, s.listId, s.listKey, s.listName)),
  );
  if (listName == null) return null;
  final songListKind = SongListPage.kindOf(source);
  if (songListKind != null) {
    final groups = ref.watch(libraryGroupsProvider).value;
    if (groups == null) return null;
    final group = groups.find(songListKind, listName);
    if (group == null) return null;
    return (
      tab: MainTab.library,
      place: ListPlace(source, group.name),
      route: () => songListRoute(kind: songListKind, title: group.name, group: group),
    );
  }
  if (source == ListSource.progression) {
    final id = ref.watch(playingProgressionProvider)?.name;
    if (id == null) return null;
    return (
      tab: MainTab.library,
      place: ListPlace(source, id),
      route: () => progressionSongsRoute(id),
    );
  }
  if (!ref.watch(aiEnabledProvider)) return null;
  final labelKind = labelKindOf(source);
  if (labelKind != null && listKey != null) {
    return (
      tab: MainTab.library,
      place: ListPlace(source, listKey),
      route: () => labelRoute(LabelKey(labelKind, listKey)),
    );
  }
  if (source == ListSource.mix && listId != null) {
    return (
      tab: MainTab.home,
      place: ListPlace(source, listId),
      route: () => soundMixRoute(listId),
    );
  }
  if (source == ListSource.mapKind && listKey != null && MapKind(listKey).isKnown) {
    return (tab: MainTab.home, place: musicMapPlace, route: () => musicMapRoute(openAt: listKey));
  }
  if (source == ListSource.mapWalk && isWalkKey(listKey)) {
    return (tab: MainTab.home, place: musicMapPlace, route: () => musicMapRoute(openAt: listKey));
  }
  return null;
});

/// Closes Now playing ([context]'s page) and shows the page of the list it plays from, as if
/// opened in that page's tab. If that page is open already, on top of a tab or over the shell, it
/// shows that one.
void openPlayingListPage(Ref ref, BuildContext context) {
  final page = ref.read(playingListPageProvider);
  // Gone, or the player is closing already.
  if (page == null || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
  var isOverShell = false;
  Navigator.of(context)
    ..pop()
    // Pages the player was opened over (from its notification) would hide the list's page. One
    // that asks before it closes, like the tag editor with changes, stays.
    ..popUntil((route) {
      isOverShell = !route.isFirst && route.settings.arguments == page.place;
      return isOverShell || route.isFirst || asksBeforeClosing(route);
    });
  if (!isOverShell) _showInTabs(ref, page);
}

void _showInTabs(Ref ref, PlayingListPage page) {
  final navigators = ref.read(tabNavigatorKeysProvider);
  bool isOnTop(MainTab tab) => _topPlaceOf(navigators[tab]!.currentState!) == page.place;
  final openTab = [ref.read(currentTabProvider), page.tab].where(isOnTop).firstOrNull;
  if (openTab == null) {
    navigators[page.tab]!.currentState!
      ..popUntil((route) => route.isFirst)
      ..push(page.route());
  } else if (page.place == musicMapPlace) {
    // The open map may be at another neighbourhood than the one that is playing, or without its walk.
    final listKey = ref.read(playerControllerProvider).listKey;
    if (listKey != null) ref.read(mapVisitRequestProvider.notifier).request(listKey);
  }
  ref.read(currentTabProvider.notifier).select(openTab ?? page.tab);
}

/// What the top page of [navigator] shows ([PlaylistPlace] or [ListPlace]), or null.
Object? _topPlaceOf(NavigatorState navigator) {
  Object? place;
  // Stops at the first route it is asked about, the top one, so nothing closes.
  navigator.popUntil((route) {
    place = route.settings.arguments;
    return true;
  });
  return place;
}
