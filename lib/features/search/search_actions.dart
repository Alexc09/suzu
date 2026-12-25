import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/enums.dart';

/// Plays [songIds] from [startIndex].
/// [listName] says what the search was ("Search: J-pop or K-pop"); null says Search.
typedef SearchPlaySongs = void Function(List<int> songIds, {int startIndex, String? listName});

void _playNothing(List<int> songIds, {int startIndex = 0, String? listName}) {}

/// Plays [songId] from [startMs] (from the start when null) and opens its lyrics.
typedef SearchPlayFromLyricLine = void Function(int songId, int? startMs);

void _playNoLine(int songId, int? startMs) {}

/// A list another feature makes that the Playlists group can find: a sound mix (named as Home
/// names it, "Calm · Paper Lanterns, Ember Road & more") or, later, a smart playlist.
@immutable
class SearchListEntry {
  const SearchListEntry({required this.id, required this.name, required this.songCount});

  /// The mix index, or the smart playlist's id, as text.
  final String id;
  final String name;
  final int songCount;

  @override
  bool operator ==(Object other) =>
      other is SearchListEntry &&
      other.id == id &&
      other.name == name &&
      other.songCount == songCount;

  @override
  int get hashCode => Object.hash(id, name, songCount);
}

/// What Search needs from other features (features never import each other). The app fills
/// this in at start by overriding [searchActionsProvider].
///
/// [onPlaySongs] and [onPlayFromLyricLine] have no-op defaults. The open callbacks are null
/// until wired; a result whose callback is null is shown but not tappable.
@immutable
class SearchActions {
  const SearchActions({
    this.onPlaySongs = _playNothing,
    this.onPlayFromLyricLine = _playNoLine,
    this.onOpenArtist,
    this.onOpenAlbum,
    this.onOpenPlaylist,
    this.onOpenFavourites,
    this.onOpenLabel,
    this.loadSoundMixes,
    this.onOpenSoundMix,
    this.loadSmartPlaylists,
    this.onOpenSmartPlaylist,
  });

  /// The player (`PlayerController` in features/player_bar).
  final SearchPlaySongs onPlaySongs;

  /// A Lyrics result: play the song from that line and open its lyrics (spec §4.9). Wired when
  /// the lyrics feature lands.
  final SearchPlayFromLyricLine onPlayFromLyricLine;

  /// Library's artist and album song lists.
  final void Function(BuildContext context, String artist)? onOpenArtist;
  final void Function(BuildContext context, int albumId, String album)? onOpenAlbum;

  /// Playlists: `openPlaylistPage` and the Favourites page in features/playlists.
  final void Function(BuildContext context, int playlistId)? onOpenPlaylist;
  final void Function(BuildContext context)? onOpenFavourites;

  /// Styles: the style or language page.
  final void Function(BuildContext context, LabelKind kind, String label)? onOpenLabel;

  /// Sound mixes for the Playlists group (AI on), named as Home names them; loaded again when
  /// new AI tags are saved. Null: no sound mixes in results.
  final Future<List<SearchListEntry>> Function()? loadSoundMixes;

  /// Opens a sound mix's page by its mix index ([SearchListEntry.id]).
  final void Function(BuildContext context, String mixId)? onOpenSoundMix;

  /// Hook for the smart-playlist feature (not built yet): its playlists show in the Playlists
  /// group (AI on) as "Smart playlist · N songs" between Favourites and the sound mixes. Null:
  /// none.
  final Future<List<SearchListEntry>> Function()? loadSmartPlaylists;
  final void Function(BuildContext context, String smartPlaylistId)? onOpenSmartPlaylist;
}

final searchActionsProvider = Provider<SearchActions>((ref) => const SearchActions());
