import 'package:flutter/material.dart';

import '../../core/shuffle/list_source.dart';
import 'favourites_page.dart';
import 'playlist_page.dart';
import 'smart/smart_playlist_page.dart';

/// Which playlist page: a playlist or a smart playlist by its id, or Favourites (no id).
typedef PlaylistPlace = ({ListSource source, int? id});

const PlaylistPlace favouritesPlace = (source: ListSource.favourites, id: null);

/// The page of [place]. Every way to open one goes through this: the route carries its [place], so
/// Now playing can see that the page is already open under it ([playlistPlaceOf]).
Route<void> playlistRoute(PlaylistPlace place) => MaterialPageRoute<void>(
  settings: RouteSettings(arguments: place),
  builder: (_) => switch (place) {
    (source: ListSource.favourites, id: _) => const FavouritesPage(),
    (source: ListSource.playlist, id: final id?) => PlaylistPage(playlistId: id),
    (source: ListSource.smartPlaylist, id: final id?) => SmartPlaylistPage(playlistId: id),
    _ => throw ArgumentError.value(place, 'place', 'Not a playlist page'),
  },
);

/// The playlist page that [route] shows, or null for any other page.
PlaylistPlace? playlistPlaceOf(Route<void> route) => switch (route.settings.arguments) {
  final PlaylistPlace place => place,
  _ => null,
};

/// Pushes a user playlist page in the current tab.
void openPlaylistPage(BuildContext context, int playlistId) =>
    Navigator.of(context).push(playlistRoute((source: ListSource.playlist, id: playlistId)));

void openFavouritesPage(BuildContext context) =>
    Navigator.of(context).push(playlistRoute(favouritesPlace));
