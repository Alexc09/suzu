import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/format/album_name.dart';
import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/song_file/song_file_menu.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/app_menu.dart';
import 'song_actions.dart';

/// The items of a song's ⋮ menu, the same on every page: Play next · Add to end of queue · Add to
/// playlist… · Go to album · Go to artist · Edit tags · Trim song · Save as a song file… · Delete
/// from phone. Left out: items the app has not wired in, Go to an unknown album or artist, and Go
/// to the kind of page the menu is on ([openedFrom]).
///
/// [context] opens the pages. The row's own, inside its list, lets the Undo of a delete sit where
/// the row was. Once its widget is gone, the items that open something do nothing.
///
/// [album] and [artist] are the names their pages go by. [leading] is the page's own item, at the
/// top. With [deletesOnlyWhileMounted], Delete from phone also does nothing once the widget of
/// [context] is gone.
List<AppMenuItem> songMenuItems(
  BuildContext context,
  WidgetRef ref, {
  required int songId,
  required String album,
  required String artist,
  ListSource? openedFrom,
  AppMenuItem? leading,
  bool deletesOnlyWhileMounted = false,
}) {
  final l10n = AppLocalizations.of(context);
  final actions = ref.read(songActionsProvider);
  final deleteSongs = ref.read(deleteSongsProvider);
  final place = SelectableSongList.readPlaceOf(context);
  final hasAlbum = !isUnknownAlbum(album) && openedFrom != ListSource.album;
  final hasArtist = !isUnknownArtist(artist) && openedFrom != ListSource.artist;
  VoidCallback whileMounted(VoidCallback open) => () {
    if (context.mounted) open();
  };

  void delete() => deleteSongs(context, [songId], place: place);

  return [
    ?leading,
    if (actions.playNext case final playNext?)
      AppMenuItem(
        icon: AppIcons.playlistPlay,
        label: l10n.libraryPlayNext,
        onSelected: () => playNext([songId]),
      ),
    if (actions.addToEndOfQueue case final addToEndOfQueue?)
      AppMenuItem(
        icon: AppIcons.queueMusic,
        label: l10n.libraryAddToEndOfQueue,
        onSelected: () => addToEndOfQueue([songId]),
      ),
    if (actions.addToPlaylist case final addToPlaylist?)
      AppMenuItem(
        icon: AppIcons.playlistAdd,
        label: l10n.libraryAddToPlaylist,
        onSelected: whileMounted(() => addToPlaylist(context, [songId])),
      ),
    if (actions.openAlbum case final openAlbum? when hasAlbum)
      AppMenuItem(
        icon: AppIcons.album,
        label: l10n.libraryGoToAlbum,
        onSelected: whileMounted(() => openAlbum(context, album)),
      ),
    if (actions.openArtist case final openArtist? when hasArtist)
      AppMenuItem(
        icon: AppIcons.person,
        label: l10n.libraryGoToArtist,
        onSelected: whileMounted(() => openArtist(context, artist)),
      ),
    if (actions.editTags case final editTags?)
      AppMenuItem(
        icon: AppIcons.edit,
        label: l10n.tagEditorMenuItem,
        onSelected: whileMounted(() => editTags(context, [songId])),
      ),
    if (actions.trimSong case final trimSong?)
      AppMenuItem(
        icon: AppIcons.contentCut,
        label: l10n.trimSongMenu,
        onSelected: whileMounted(() => trimSong(context, songId)),
      ),
    ?songFileMenuItem(context, ref.read(songFileMenuProvider), songId),
    AppMenuItem(
      icon: AppIcons.delete,
      label: l10n.deleteFromPhone,
      onSelected: deletesOnlyWhileMounted ? whileMounted(delete) : delete,
    ),
  ];
}
