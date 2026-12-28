import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What Now playing needs from other features for its ⋮ menu and its Add button, filled in by
/// the app. A menu item whose part is null is left out.
@immutable
class NowPlayingMenuSeams {
  const NowPlayingMenuSeams({
    this.openTagEditor,
    this.openTrimSong,
    this.openDesk,
    this.openAddToPlaylist,
  });

  /// ⋮ › Edit tags: opens the tag editor for one song.
  final void Function(BuildContext context, int songId)? openTagEditor;

  /// ⋮ › Trim song: opens Trim song for one song over the player.
  final void Function(BuildContext context, int songId)? openTrimSong;

  /// ⋮ › Suzu on your desk: opens the page for a phone on a stand, for whatever plays.
  final void Function(BuildContext context)? openDesk;

  /// Add: opens "Add to playlist" for one song.
  final Future<void> Function(BuildContext context, int songId)? openAddToPlaylist;
}

final nowPlayingMenuSeamsProvider = Provider<NowPlayingMenuSeams>(
  (ref) => const NowPlayingMenuSeams(),
);
