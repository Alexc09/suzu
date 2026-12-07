import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/delete/delete_songs_seam.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';

import 'library_groups.dart';
import 'library_providers.dart';
import 'library_seams.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/core/shuffle/shuffle_split_button.dart';
import 'library_song_row.dart';
import 'song_menu.dart';
import '../../core/shuffle/list_source.dart';

/// Which list a song list page shows, so a song's menu can leave out
/// "Go to album" on that album's own page.
enum SongListKind { album, artist, folder }

/// The generic song list (spec §4.6), used for an album, an artist or a
/// folder: large title, "12 songs", a header with Shuffle and Play, then song rows.
class SongListPage extends ConsumerWidget {
  const SongListPage({super.key, required this.title, required this.songIds, required this.kind});

  final String title;

  /// In list order.
  final List<int> songIds;
  final SongListKind kind;

  /// What the shuffle snackbar calls this list.
  ListSource get _source => switch (kind) {
    SongListKind.album => ListSource.album,
    SongListKind.artist => ListSource.artist,
    SongListKind.folder => ListSource.folder,
  };

  /// Tells this page's list apart for selection mode and the In-list Undo strip.
  Object get listKey => (kind.name, title);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final songsById = ref.watch(librarySongsByIdProvider);
    final actions = ref.watch(librarySongActionsProvider);
    return TabPageScaffold(
      title: title,
      slivers: [
        SliverToBoxAdapter(child: LargePageTitle(title)),
        ...switch (songsById) {
          AsyncData(value: final byId) => _songSlivers(context, ref, byId, actions, l10n),
          AsyncError() => [
            SliverToBoxAdapter(
              child: EmptyState(
                icon: AppIcons.errorIcon,
                title: l10n.libraryLoadError,
                actions: [
                  PillButton(
                    label: l10n.libraryTryAgain,
                    style: PillButtonStyle.tonal,
                    onPressed: () => ref.invalidate(librarySongsProvider),
                  ),
                ],
              ),
            ),
          ],
          _ => [const SliverToBoxAdapter(child: ListSkeleton())],
        },
      ],
    );
  }

  List<Widget> _songSlivers(
    BuildContext context,
    WidgetRef ref,
    Map<int, LibrarySong> byId,
    LibrarySongActions actions,
    AppLocalizations l10n,
  ) {
    // A song may have gone missing since the page opened; show the rest.
    final songs = [for (final id in songIds) ?byId[id]];
    final ids = [for (final s in songs) s.id];
    final withStrip = SongListWithStrip.of(ref, listKey, ids);
    final undo = ref.watch(inListUndoProvider);
    if (songs.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: EmptyState(icon: AppIcons.libraryMusic, title: l10n.songCount(0)),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            0,
            AppSpacing.listSide,
            AppSpacing.sm,
          ),
          child: _ListHeader(
            songsHere: Text(
              l10n.librarySongsHere(songs.length),
              style: context.appText.rowSubtitle.copyWith(color: context.colors.onSurfaceVariant),
            ),
            buttons: [
              // The design's order (user decision 2026-12-06): an album's Edit tags first (where a
              // playlist has its ⋮), then Shuffle, then the small Play button at the end.
              if (kind == SongListKind.album)
                Semantics(
                  label: l10n.tagEditorEditAlbumLabel(ids.length),
                  excludeSemantics: true,
                  button: true,
                  child: PillButton(
                    label: l10n.tagEditorEditAlbum,
                    icon: AppIcons.edit,
                    style: PillButtonStyle.outline,
                    isSoft: true,
                    onPressed: () => actions.editTags(context, ids, listName: title),
                  ),
                ),
              ShuffleSplitButton(
                onShuffle: () =>
                    actions.shuffleSongs(context, ids, listName: title, source: _source),
                onOptions: () => actions.shuffleSongs(
                  context,
                  ids,
                  listName: title,
                  withOptions: true,
                  source: _source,
                ),
              ),
              PillButton(
                label: l10n.play,
                icon: AppIcons.playArrow,
                isIconFilled: true,
                isSoft: true,
                onPressed: () => actions.playSongs(ids, listName: title, source: _source),
              ),
            ],
          ),
        ),
      ),
      SelectableSongList(
        listKey: listKey,
        songIds: ids,
        child: SliverList.builder(
          itemCount: withStrip.itemCount,
          itemBuilder: (context, itemIndex) {
            if (withStrip.isStrip(itemIndex)) return InListUndoStrip(undo: undo!);
            final index = withStrip.songIndex(itemIndex);
            final song = songs[index];
            return Builder(
              builder: (rowContext) => LibrarySongRow(
                song: song,
                onTap: () =>
                    actions.playSongs(ids, startIndex: index, listName: title, source: _source),
                onMore: () => showLibrarySongMenu(rowContext, ref, song, from: kind),
              ),
            );
          },
        ),
      ),
    ];
  }
}

/// "12 songs here" and the header buttons. With three buttons (an album page's "Edit tags")
/// the buttons move under the text when they don't fit (200% text); otherwise one row.
class _ListHeader extends StatelessWidget {
  const _ListHeader({required this.songsHere, required this.buttons});

  final Widget songsHere;
  final List<Widget> buttons;

  static const int _buttonsInOneRow = 2;

  @override
  Widget build(BuildContext context) {
    if (buttons.length <= _buttonsInOneRow) {
      return Row(
        children: [
          Expanded(child: songsHere),
          for (final (index, button) in buttons.indexed) ...[
            if (index > 0) const SizedBox(width: AppSpacing.xs),
            button,
          ],
        ],
      );
    }
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AppSpacing.xs,
      children: [
        songsHere,
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.end,
          children: buttons,
        ),
      ],
    );
  }
}

/// The song ⋮ menu (spec §3): Play next · Add to end of queue · Add to
/// playlist… · Go to album (if known) · Go to artist (if known) · Edit tags · Delete from
/// phone. The album or artist page the menu was opened on is left out. [rowContext] is the
/// row's, inside its list, so a delete knows where the row was.
Future<void> showLibrarySongMenu(
  BuildContext rowContext,
  WidgetRef ref,
  LibrarySong song, {
  SongListKind? from,
}) {
  final l10n = AppLocalizations.of(rowContext);
  final actions = ref.read(librarySongActionsProvider);
  final hasAlbum = !isUnknownAlbum(song.album) && from != SongListKind.album;
  final hasArtist = !isUnknownArtist(song.artist) && from != SongListKind.artist;
  final deleteSongs = ref.read(deleteSongsProvider);
  final place = SelectableSongList.readPlaceOf(rowContext);
  return showRowMenu(rowContext, [
    AppMenuItem(
      icon: AppIcons.playlistPlay,
      label: l10n.libraryPlayNext,
      onSelected: () => actions.playNext([song.id]),
    ),
    AppMenuItem(
      icon: AppIcons.queueMusic,
      label: l10n.libraryAddToEndOfQueue,
      onSelected: () => actions.addToEndOfQueue([song.id]),
    ),
    AppMenuItem(
      icon: AppIcons.playlistAdd,
      label: l10n.libraryAddToPlaylist,
      onSelected: () => actions.addToPlaylist(rowContext, [song.id]),
    ),
    if (hasAlbum)
      AppMenuItem(
        icon: AppIcons.album,
        label: l10n.libraryGoToAlbum,
        onSelected: () => openGroupPage(rowContext, ref, SongListKind.album, song.album.trim()),
      ),
    if (hasArtist)
      AppMenuItem(
        icon: AppIcons.person,
        label: l10n.libraryGoToArtist,
        onSelected: () => openGroupPage(rowContext, ref, SongListKind.artist, song.artist.trim()),
      ),
    AppMenuItem(
      icon: AppIcons.edit,
      label: l10n.tagEditorMenuItem,
      onSelected: () => actions.editTags(rowContext, [song.id]),
    ),
    if (actions.trimSong case final trimSong?)
      AppMenuItem(
        icon: AppIcons.contentCut,
        label: l10n.trimSongMenu,
        onSelected: () => trimSong(rowContext, song.id),
      ),
    AppMenuItem(
      icon: AppIcons.delete,
      label: l10n.deleteFromPhone,
      onSelected: () => deleteSongs(rowContext, [song.id], place: place),
    ),
  ]);
}

/// Opens the song list of the album or artist called [name].
Future<void> openGroupPage(BuildContext context, WidgetRef ref, SongListKind kind, String name) =>
    openSongGroup(context, kind, name);

/// Pushes the song list of the album, artist or folder called [name]; does nothing when the
/// library has no such group. For other features (through lib/app), which have no WidgetRef.
Future<void> openSongGroup(BuildContext context, SongListKind kind, String name) async {
  // Listened to while it loads: a provider nobody listens to pauses, so if the songs changed
  // during the load (a scan, a delete) a plain read's future would never complete.
  final groupsWhileLoading = ProviderScope.containerOf(
    context,
    listen: false,
  ).listen(libraryGroupsProvider.future, (_, _) {});
  final LibraryGroups groups;
  try {
    groups = await groupsWhileLoading.read();
  } finally {
    groupsWhileLoading.close();
  }
  final list = switch (kind) {
    SongListKind.album => groups.albums,
    SongListKind.artist => groups.artists,
    SongListKind.folder => groups.folders,
  };
  final group = list.where((g) => !g.isUnknown && g.name == name).firstOrNull;
  if (group == null || !context.mounted) return;
  pushSongList(context, kind: kind, title: name, songIds: group.songIds);
}

void pushSongList(
  BuildContext context, {
  required SongListKind kind,
  required String title,
  required List<int> songIds,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => SongListPage(title: title, songIds: songIds, kind: kind),
    ),
  );
}
