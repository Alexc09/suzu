import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/delete/delete_songs_seam.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';
import 'package:music_player/core/song_file/song_file_menu.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/widgets/app_top_bar.dart';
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
import '../../core/navigation/list_place.dart';
import '../../core/shuffle/list_source.dart';

/// Which list a song list page shows, so a song's menu can leave out
/// "Go to album" on that album's own page.
enum SongListKind { album, artist, folder }

/// The generic song list (spec §4.6), used for an album, an artist or a
/// folder: large title, "12 songs" under it, Shuffle and Play, then song rows. It follows its group
/// in the library.
class SongListPage extends ConsumerStatefulWidget {
  const SongListPage({super.key, required this.title, required this.group, required this.kind});

  final String title;

  /// The group as it is when the page opens.
  final SongGroup group;
  final SongListKind kind;

  /// What the shuffle snackbar calls this list.
  ListSource get _source => sourceOf(kind);

  static ListSource sourceOf(SongListKind kind) => switch (kind) {
    SongListKind.album => ListSource.album,
    SongListKind.artist => ListSource.artist,
    SongListKind.folder => ListSource.folder,
  };

  /// The list that plays as [source], or null for any other kind of list.
  static SongListKind? kindOf(ListSource source) => switch (source) {
    ListSource.album => SongListKind.album,
    ListSource.artist => SongListKind.artist,
    ListSource.folder => SongListKind.folder,
    _ => null,
  };

  /// Tells this page's list apart for selection mode and the In-list Undo strip.
  Object get listKey => (kind.name, title);

  @override
  ConsumerState<SongListPage> createState() => _SongListPageState();
}

class _SongListPageState extends ConsumerState<SongListPage> {
  /// The group as the library last had it. It stays when the group is gone (the album was renamed,
  /// its last song left), so the page keeps the songs that are still on the phone.
  late SongGroup _group = widget.group;

  @override
  Widget build(BuildContext context) {
    _group =
        ref.watch(
          libraryGroupsProvider.select(
            (groups) => groups.value?.find(widget.kind, _group.name, isUnknown: _group.isUnknown),
          ),
        ) ??
        _group;
    final l10n = AppLocalizations.of(context);
    return SongListView(
      title: widget.title,
      subtitleOf: (count) => count == 0 ? null : l10n.songCount(count),
      songIds: AsyncData(_group.songIds),
      listKey: widget.listKey,
      source: widget._source,
      kind: widget.kind,
    );
  }
}

/// The look of a song list page, for any list that the Library knows by its songs' ids: large title, a line
/// under it, Shuffle and Play, then song rows.
class SongListView extends ConsumerWidget {
  const SongListView({
    super.key,
    required this.title,
    required this.subtitleOf,
    required this.songIds,
    required this.listKey,
    required this.source,
    this.sourceKey,
    this.kind,
    this.empty,
    this.onRetry,
  });

  final String title;

  /// The line under the title, for the number of rows; null: none.
  final String? Function(int songCount) subtitleOf;

  /// In the order of the rows. Those that are not on the phone are left out.
  final AsyncValue<List<int>> songIds;

  /// Tells this list apart for selection mode and the In-list Undo strip.
  final Object listKey;

  /// What the shuffle snackbar calls this list.
  final ListSource source;

  /// Which list of [source] it is, when its title can change; null: the title says it.
  final String? sourceKey;

  /// Null: the list is not an album, an artist or a folder.
  final SongListKind? kind;

  /// In place of the rows and the buttons when there are no songs; null: "No songs".
  final Widget? empty;

  /// "Try again" when the songs did not load, besides reading the library again.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final songsById = ref.watch(librarySongsByIdProvider);
    final actions = ref.watch(librarySongActionsProvider);
    // The groups come a moment after the songs: a song that has just gone is still in its group.
    final songCount = switch ((songsById, songIds)) {
      (AsyncData(value: final byId), AsyncData(value: final ids)) =>
        ids.where(byId.containsKey).length,
      _ => 0,
    };
    return TabPageScaffold(
      title: title,
      slivers: [
        SliverToBoxAdapter(child: LargePageTitle(title, subtitle: subtitleOf(songCount))),
        ...switch ((songsById, songIds)) {
          (AsyncData(value: final byId), AsyncData(value: final ids)) => _songSlivers(
            context,
            ref,
            ids,
            byId,
            actions,
            l10n,
          ),
          (AsyncError(), _) || (_, AsyncError()) => [
            SliverToBoxAdapter(
              child: EmptyState(
                icon: AppIcons.errorIcon,
                title: l10n.libraryLoadError,
                actions: [
                  PillButton(
                    label: l10n.libraryTryAgain,
                    style: PillButtonStyle.tonal,
                    onPressed: () {
                      ref.invalidate(librarySongsProvider);
                      onRetry?.call();
                    },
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
    List<int> songIds,
    Map<int, LibrarySong> byId,
    LibrarySongActions actions,
    AppLocalizations l10n,
  ) {
    final songs = [for (final id in songIds) ?byId[id]];
    final ids = [for (final s in songs) s.id];
    final withStrip = SongListWithStrip.of(ref, listKey, ids);
    final undo = ref.watch(inListUndoProvider);
    if (songs.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: empty ?? EmptyState(icon: AppIcons.libraryMusic, title: l10n.songCount(0)),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            AppSpacing.xs,
            AppSpacing.listSide,
            AppSpacing.sm,
          ),
          child: Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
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
                onShuffle: () => actions.shuffleSongs(
                  context,
                  ids,
                  listName: title,
                  source: source,
                  listKey: sourceKey,
                ),
                onOptions: () => actions.shuffleSongs(
                  context,
                  ids,
                  listName: title,
                  withOptions: true,
                  source: source,
                  listKey: sourceKey,
                ),
              ),
              PillButton(
                label: l10n.play,
                icon: AppIcons.playArrow,
                isIconFilled: true,
                isSoft: true,
                onPressed: () =>
                    actions.playSongs(ids, listName: title, source: source, listKey: sourceKey),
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
                onTap: () => actions.playSongs(
                  ids,
                  startIndex: index,
                  listName: title,
                  source: source,
                  listKey: sourceKey,
                ),
                onMore: () => showLibrarySongMenu(rowContext, ref, song, from: kind),
              ),
            );
          },
        ),
      ),
    ];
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
    ?songFileMenuItem(rowContext, ref.read(songFileMenuProvider), song.id),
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
  final group = groups.find(kind, name);
  if (group == null || !context.mounted) return;
  pushSongList(context, kind: kind, title: name, group: group);
}

void pushSongList(
  BuildContext context, {
  required SongListKind kind,
  required String title,
  required SongGroup group,
}) {
  final page = songListRoute(kind: kind, title: title, group: group);
  // Not listened to: this runs on a tap.
  final frame = context.getInheritedWidgetOfExactType<AppTopBarHost>()?.frameOverShell;
  Navigator.of(context).push(frame?.call(page) ?? page);
}

extension LibraryGroupsLookup on LibraryGroups {
  /// The album, artist or folder called [name] ([SongGroup.name]), or null when the library has none.
  SongGroup? find(SongListKind kind, String name, {bool isUnknown = false}) {
    final groups = switch (kind) {
      SongListKind.album => albums,
      SongListKind.artist => artists,
      SongListKind.folder => folders,
    };
    return groups.where((g) => g.isUnknown == isUnknown && g.name == name).firstOrNull;
  }
}

/// The page of an album, an artist or a folder. Every way to open one goes through this: the route
/// carries its [ListPlace].
MaterialPageRoute<void> songListRoute({
  required SongListKind kind,
  required String title,
  required SongGroup group,
}) => MaterialPageRoute<void>(
  settings: RouteSettings(arguments: ListPlace(SongListPage.sourceOf(kind), title)),
  builder: (_) => SongListPage(title: title, group: group, kind: kind),
);
