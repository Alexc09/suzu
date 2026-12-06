import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/database/enums.dart';

/// Plays [songIds] from [startIndex].
/// Search leaves [listName] null: "Playing from" then says Search.
typedef SearchPlaySongs = void Function(List<int> songIds, {int startIndex, String? listName});

void _playNothing(List<int> songIds, {int startIndex = 0, String? listName}) {}

/// Plays [songId] from [startMs] (from the start when null) and opens its lyrics.
typedef SearchPlayFromLyricLine = void Function(int songId, int? startMs);

void _playNoLine(int songId, int? startMs) {}

bool _isBlank(String tag) => tag.trim().isEmpty;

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
    this.onPlayNext,
    this.onAddToEnd,
    this.onAddToPlaylist,
    this.onEditTags,
    this.isUnknownAlbum = _isBlank,
    this.isUnknownArtist = _isBlank,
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

  /// A song result's ⋮ menu (design tonal-search.js): the queue's Play next and Add to end of
  /// queue, Playlists' Add to playlist sheet and the tag editor. A null one hides its item.
  final void Function(List<int> songIds)? onPlayNext;
  final void Function(List<int> songIds)? onAddToEnd;
  final void Function(BuildContext context, List<int> songIds)? onAddToPlaylist;
  final void Function(BuildContext context, List<int> songIds)? onEditTags;

  /// Library's rules for an album or artist tag that stands for "unknown" (empty, or a junk tag
  /// like `<unknown>`): a song result's menu has no Go to album / Go to artist for those.
  final bool Function(String album) isUnknownAlbum;
  final bool Function(String artist) isUnknownArtist;
}

final searchActionsProvider = Provider<SearchActions>((ref) => const SearchActions());
