import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/enums.dart';

/// Plays [songIds] from [startIndex], shuffled when [shuffle] is true.
typedef SearchPlaySongs =
    void Function(List<int> songIds, {int startIndex, bool shuffle});

void _playNothing(
  List<int> songIds, {
  int startIndex = 0,
  bool shuffle = false,
}) {}

/// What Search needs from other features (features never import each other). The app fills
/// this in at start by overriding [searchActionsProvider].
///
/// [onPlaySongs] has a no-op default. The open callbacks are null until wired; a result whose
/// callback is null is shown but not tappable.
@immutable
class SearchActions {
  const SearchActions({
    this.onPlaySongs = _playNothing,
    this.onOpenArtist,
    this.onOpenAlbum,
    this.onOpenPlaylist,
    this.onOpenFavourites,
    this.onOpenLabel,
  });

  /// The player (`PlayerController` in features/player_bar).
  final SearchPlaySongs onPlaySongs;

  /// Library's artist and album song lists.
  final void Function(BuildContext context, String artist)? onOpenArtist;
  final void Function(BuildContext context, int albumId, String album)?
  onOpenAlbum;

  /// Playlists: `openPlaylistPage` and the Favourites page in features/playlists.
  final void Function(BuildContext context, int playlistId)? onOpenPlaylist;
  final void Function(BuildContext context)? onOpenFavourites;

  /// Styles: the style or language page.
  final void Function(BuildContext context, LabelKind kind, String label)?
  onOpenLabel;
}

final searchActionsProvider = Provider<SearchActions>(
  (ref) => const SearchActions(),
);

/// The AI master switch (spec §6.1). There is no settings store yet; the app overrides this
/// with the Settings value. Off hides the filters, Browse by and the label results.
final searchAiEnabledProvider = Provider<bool>((ref) => true);
