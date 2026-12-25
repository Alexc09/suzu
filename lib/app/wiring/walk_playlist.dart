import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/save_or_tell.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/logic/labels.dart' show shownStyleName;
import '../../data/music_map/map_kind.dart';
import '../../data/music_map/map_walk.dart';
import '../../data/providers.dart';
import '../../features/music_map/map_kind_names.dart';
import '../../features/playlists/add_to_playlist_view_model.dart';
import '../../features/playlists/add_to_playlist_words.dart';
import '../../features/playlists/add_to_playlist_writer.dart';
import '../../features/playlists/playlist_name_sheet.dart';
import '../../features/playlists/playlist_names.dart';
import '../../shared/song_lists/library_songs.dart';

/// "Save as playlist" of a walk over the music map: asks for the name, then saves, with Undo.
/// [context] is the map's.
Future<void> saveWalkAsNewPlaylist(BuildContext context, Ref ref, MapWalk walk) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final writer = ref.read(addToPlaylistWriterProvider);
  final takenNames = await ref.read(playlistRepositoryProvider).allNames();
  if (!context.mounted) return;
  final name = await showPlaylistNameSheet(
    context,
    title: l10n.playlistsNameNewTitle,
    subtitle: l10n.mapWalkSaveSubtitle(l10n.mapSongs(walk.songIds.length)),
    initialName: suggestPlaylistName(
      walkPlaylistName(l10n, walk),
      (number) => walkPlaylistName(l10n, walk, number: number),
      [...takenNames, l10n.playlistsFavourites],
    ),
    confirmLabel: l10n.playlistsCreate,
  );
  if (name == null) return;
  // Songs can leave the library while the sheet is open.
  final library = ref.read(librarySongsByIdProvider).value;
  final songIds = [
    for (final id in walk.songIds)
      if (library?.containsKey(id) ?? true) id,
  ];
  final changes = PlaylistChanges(songIds: songIds, newPlaylistName: name);
  final saved = await saveOrTellOn(messenger, () => writer.save(changes));
  if (saved == null || !messenger.mounted) return;
  showAppSnackBarOn(
    messenger,
    // Not the words from before the sheet: the app's language can have changed meanwhile.
    message: addToPlaylistMessage(
      AppLocalizations.of(messenger.context),
      changes,
      AddToPlaylistState(songCount: songIds.length),
    ),
    onUndo: () => writer.undo(saved),
  );
}

/// "Walk from Jazz to Rock", or "Walk from Jazz and back"; with [number], "Walk from Jazz to Rock 2".
/// Never longer than a playlist's name can be: a long one first loses the genres behind its styles
/// ("Nordic (Folk, world and country)"), then its end.
String walkPlaylistName(AppLocalizations l10n, MapWalk walk, {int? number}) {
  final from = walk.stops.first.kind;
  final to = walk.stops.last.kind;
  String numbered(String name) => number == null ? name : l10n.mapWalkNameNumbered(name, number);
  String nameWith(String Function(MapKind kind) nameOf) =>
      from == to ? l10n.mapWalkNameBack(nameOf(from)) : l10n.mapWalkName(nameOf(from), nameOf(to));
  int excess(String name) => numbered(name).characters.length - maxPlaylistNameLength;

  final full = nameWith((kind) => mapKindName(l10n, kind));
  if (excess(full) <= 0) return numbered(full);
  final short = nameWith(
    (kind) => kind.isStyle ? shownStyleName(kind.tag) : mapKindName(l10n, kind),
  );
  if (excess(short) <= 0) return numbered(short);
  const cut = '…';
  final kept = short.characters.skipLast(excess(short) + cut.length).toString().trimRight();
  return numbered('$kept$cut');
}
