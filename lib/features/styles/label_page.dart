import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/delete/delete_songs_seam.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/core/shuffle/shuffle_split_button.dart';

import 'label_row.dart';
import 'styles_analysis_card.dart';
import 'style_song.dart';
import 'styles_providers.dart';
import 'styles_state.dart';

void openLabelPage(BuildContext context, LabelKey key) {
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LabelPage(labelKey: key)));
}

/// A style or language page (spec §4.5): title, "Pop · 84 songs", Play, the
/// Pin chip and ⋮, the info line, the songs, and the songs the user took out.
class LabelPage extends ConsumerWidget {
  const LabelPage({super.key, required this.labelKey});

  final LabelKey labelKey;

  /// Tells this page's list apart for selection mode and the In-list Undo strip.
  Object get listKey => ('label', labelKey.kind, labelKey.label);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final name = labelName(l10n, labelKey);
    final state = ref.watch(stylesStateProvider);
    return TabPageScaffold(
      title: name,
      slivers: [
        SliverToBoxAdapter(child: LargePageTitle(name)),
        ...switch (state) {
          AsyncValue(:final value?) => _content(context, ref, l10n, value),
          AsyncError() => [
            SliverToBoxAdapter(
              child: EmptyState(icon: AppIcons.errorIcon, title: l10n.libraryLoadError),
            ),
          ],
          _ => [const SliverToBoxAdapter(child: ListSkeleton())],
        },
      ],
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    StylesState state,
  ) {
    if (!state.hasAnalysisStarted) {
      return [
        const SliverToBoxAdapter(child: StylesAnalysisCard()),
        SliverToBoxAdapter(
          child: EmptyState(
            icon: AppIcons.hourglassTop,
            title: l10n.stylesNotStartedTitle,
            message: l10n.stylesNotStartedText,
          ),
        ),
      ];
    }
    final songIds = state.songIdsOf(labelKey);
    final removed = state.removedByLabel[labelKey] ?? const <RemovedSong>[];
    final songs = ref.watch(styleSongsProvider(StyleSongIds(songIds)));
    final removedSongs = ref.watch(
      styleSongsProvider(StyleSongIds([for (final r in removed) r.songId])),
    );
    final shownSongs = songs.value ?? const <LibrarySong>[];
    final shownIds = [for (final s in shownSongs) s.id];
    final withStrip = SongListWithStrip.of(ref, listKey, shownIds);
    final undo = ref.watch(inListUndoProvider);
    final actions = ref.read(stylesSongActionsProvider);
    final name = labelName(l10n, labelKey);

    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            0,
            AppSpacing.textSide,
            AppSpacing.md,
          ),
          child: Text(
            labelMetaText(
              l10n,
              labelKey,
              songIds.length,
              isAnalysing: ref.watch(isAnalysisRunningProvider),
            ),
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant),
          ),
        ),
      ),
      SliverToBoxAdapter(
        child: _ActionsRow(labelKey: labelKey, state: state, songIds: shownIds),
      ),
      const SliverToBoxAdapter(child: StylesAnalysisCard()),
      SliverToBoxAdapter(
        child: _Note(
          icon: AppIcons.autoAwesome,
          text: _infoText(l10n, ref.watch(tuningProvider).labels, name),
        ),
      ),
      if (removed.isEmpty && songIds.isNotEmpty)
        SliverToBoxAdapter(
          child: _Note(icon: AppIcons.lightbulb, text: l10n.stylesTip(name)),
        ),
      if (songs.isLoading && songs.value == null)
        const SliverToBoxAdapter(child: ListSkeleton())
      else if (shownSongs.isEmpty)
        SliverToBoxAdapter(
          child: EmptyState(
            icon: AppIcons.graphicEq,
            title: l10n.stylesEmptyTitle,
            message: removed.isEmpty ? null : l10n.stylesEmptyText,
          ),
        )
      else
        SelectableSongList(
          listKey: listKey,
          songIds: shownIds,
          child: SliverList.builder(
            itemCount: withStrip.itemCount,
            itemBuilder: (context, itemIndex) {
              if (withStrip.isStrip(itemIndex)) return InListUndoStrip(undo: undo!);
              final index = withStrip.songIndex(itemIndex);
              final song = shownSongs[index];
              return Builder(
                builder: (rowContext) => StyleSongRow(
                  song: song,
                  onTap: () => actions.playSongs(
                    shownIds,
                    startIndex: index,
                    listName: labelName(l10n, labelKey),
                  ),
                  onMore: () => _showSongMenu(rowContext, ref, song),
                ),
              );
            },
          ),
        ),
      if (removed.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.xl,
              AppSpacing.textSide,
              AppSpacing.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(
                l10n.libraryJoined(l10n.stylesRemovedByYou, l10n.songCount(removed.length)),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: removedSongs.value?.length ?? 0,
          itemBuilder: (context, index) {
            final song = removedSongs.value![index];
            final fix = removed.firstWhere((r) => r.songId == song.id);
            // Its own Material: the page's ColoredBox would hide the ink.
            return Material(
              type: MaterialType.transparency,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide),
                title: Text(song.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text(l10n.stylesYouSaidNot(name)),
                trailing: OutlinedButton(
                  onPressed: () async {
                    await ref.read(stylesActionsProvider).putBack(fix);
                    if (context.mounted) {
                      showAppSnackBar(context, message: l10n.stylesPutBackIn(name));
                    }
                  },
                  child: Text(l10n.stylesPutBack),
                ),
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: _Note(icon: AppIcons.verifiedUser, text: l10n.stylesChangesStay),
        ),
      ],
    ];
  }

  /// The info line: why a song is under this label.
  String _infoText(AppLocalizations l10n, LabelTuning tuning, String name) {
    int percent(double score) => (score * 100).round();
    switch (labelKey.kind) {
      case LabelKind.style:
        return l10n.stylesStyleInfo(name);
      case LabelKind.language:
        return l10n.stylesLanguageInfo(percent(tuning.languageMinConfidence), name);
      case LabelKind.sound:
        final info = l10n.stylesSoundInfo(
          percent(tuning.soundMinScore),
          l10n.soundTagNameLower(labelKey.label),
        );
        // "Electronic" is also a style group (user decision, 2026-12-04).
        return labelKey.soundTag == SoundTag.electronic
            ? l10n.sentencesJoined(info, l10n.stylesSoundNotStyleGroup)
            : info;
      case LabelKind.instrument:
        return l10n.stylesInstrumentInfo(
          l10n.instrumentTagNameLower(labelKey.label),
          tuning.instrumentTopRank,
          percent(tuning.instrumentMinScore),
        );
    }
  }

  /// The song menu on a style page (spec §3): Not K-pop · Play next · Add to end of queue · Add
  /// to playlist… · Go to album · Go to artist · Delete from phone, in the Library menu's order.
  /// Items whose action the app has not wired in, and Go to items for unknown tags, are left out.
  Future<void> _showSongMenu(BuildContext rowContext, WidgetRef ref, LibrarySong song) async {
    final l10n = AppLocalizations.of(rowContext);
    final songActions = ref.read(stylesSongActionsProvider);
    final name = labelName(l10n, labelKey);
    final deleteSongs = ref.read(deleteSongsProvider);
    final place = SelectableSongList.readPlaceOf(rowContext);
    final openAlbum = songActions.openAlbum;
    final openArtist = songActions.openArtist;
    final hasAlbum = openAlbum != null && !songActions.isUnknownAlbum(song.album);
    final hasArtist = openArtist != null && !songActions.isUnknownArtist(song.artist);
    final box = rowContext.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(rowContext).context.findRenderObject()! as RenderBox;
    final anchor = box.localToGlobal(
      Offset(box.size.width, box.size.height / 2),
      ancestor: overlay,
    );
    final picked = await showMenu<_SongMenuChoice>(
      context: rowContext,
      position: RelativeRect.fromLTRB(anchor.dx, anchor.dy, overlay.size.width - anchor.dx, 0),
      color: rowContext.colors.surfaceContainerHigh,
      items: [
        _menuItem(
          rowContext,
          _SongMenuChoice.notThisLabel,
          AppIcons.block,
          l10n.stylesNotLabel(name),
        ),
        _menuItem(
          rowContext,
          _SongMenuChoice.playNext,
          AppIcons.playlistPlay,
          l10n.libraryPlayNext,
        ),
        _menuItem(
          rowContext,
          _SongMenuChoice.addToEnd,
          AppIcons.queueMusic,
          l10n.libraryAddToEndOfQueue,
        ),
        if (songActions.addToPlaylist != null)
          _menuItem(
            rowContext,
            _SongMenuChoice.addToPlaylist,
            AppIcons.playlistAdd,
            l10n.libraryAddToPlaylist,
          ),
        if (hasAlbum)
          _menuItem(rowContext, _SongMenuChoice.goToAlbum, AppIcons.album, l10n.libraryGoToAlbum),
        if (hasArtist)
          _menuItem(
            rowContext,
            _SongMenuChoice.goToArtist,
            AppIcons.person,
            l10n.libraryGoToArtist,
          ),
        _menuItem(
          rowContext,
          _SongMenuChoice.deleteFromPhone,
          AppIcons.delete,
          l10n.deleteFromPhone,
        ),
      ],
    );
    switch (picked) {
      case _SongMenuChoice.notThisLabel:
        final undo = await ref.read(stylesActionsProvider).removeSong(song.id, labelKey);
        if (rowContext.mounted) {
          showAppSnackBar(rowContext, message: l10n.stylesRemovedFrom(name), onUndo: undo);
        }
      case _SongMenuChoice.playNext:
        songActions.playNext([song.id]);
      case _SongMenuChoice.addToEnd:
        songActions.addToEndOfQueue([song.id]);
      case _SongMenuChoice.addToPlaylist:
        if (rowContext.mounted) songActions.addToPlaylist?.call(rowContext, [song.id]);
      case _SongMenuChoice.goToAlbum:
        if (rowContext.mounted) openAlbum?.call(rowContext, song.album.trim());
      case _SongMenuChoice.goToArtist:
        if (rowContext.mounted) openArtist?.call(rowContext, song.artist.trim());
      case _SongMenuChoice.deleteFromPhone:
        if (rowContext.mounted) await deleteSongs(rowContext, [song.id], place: place);
      case null:
        break; // Menu closed without a choice.
    }
  }

  PopupMenuItem<_SongMenuChoice> _menuItem(
    BuildContext context,
    _SongMenuChoice value,
    IconData icon,
    String label,
  ) => PopupMenuItem(
    value: value,
    height: AppSizes.minTouchTarget,
    child: Row(
      children: [
        Icon(icon, size: 20, color: context.colors.onSurfaceVariant),
        const SizedBox(width: AppSpacing.md),
        Flexible(child: Text(label)),
      ],
    ),
  );
}

enum _SongMenuChoice {
  notThisLabel,
  playNext,
  addToEnd,
  addToPlaylist,
  goToAlbum,
  goToArtist,
  deleteFromPhone,
}

class _ActionsRow extends ConsumerWidget {
  const _ActionsRow({required this.labelKey, required this.state, required this.songIds});

  final LabelKey labelKey;
  final StylesState state;
  final List<int> songIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isPinned = state.isPinned(labelKey);
    final actions = ref.read(stylesActionsProvider);
    Future<void> shuffle({bool withOptions = false}) => ref
        .read(stylesSongActionsProvider)
        .shuffleSongs(
          context,
          songIds,
          listName: labelName(l10n, labelKey),
          withOptions: withOptions,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: Row(
        children: [
          PillButton(
            label: l10n.play,
            icon: AppIcons.playArrow,
            onPressed: songIds.isEmpty
                ? null
                : () => ref
                      .read(stylesSongActionsProvider)
                      .playSongs(songIds, listName: labelName(l10n, labelKey)),
          ),
          const SizedBox(width: AppSpacing.sm),
          ShuffleSplitButton(
            onShuffle: songIds.isEmpty ? null : () => shuffle(),
            onOptions: songIds.isEmpty ? null : () => shuffle(withOptions: true),
          ),
          FilterChip(
            avatar: isPinned ? null : const Icon(AppIcons.pushPin, size: 18),
            label: Text(isPinned ? l10n.stylesPinned : l10n.stylesPin),
            selected: isPinned,
            onSelected: (_) => actions.togglePin(labelKey),
          ),
          const Spacer(),
          PopupMenuButton<bool>(
            tooltip: l10n.stylesMoreFor(labelName(l10n, labelKey)),
            icon: const Icon(AppIcons.moreVert),
            itemBuilder: (context) => [
              PopupMenuItem(
                value: true,
                child: Text(isPinned ? l10n.stylesUnpinFromStyles : l10n.stylesPinToStyles),
              ),
              PopupMenuItem(value: false, child: Text(l10n.stylesHideLabel)),
            ],
            onSelected: (isPinChoice) async {
              if (isPinChoice) {
                await actions.togglePin(labelKey);
                return;
              }
              final undo = await actions.hide(labelKey);
              if (!context.mounted) return;
              // The snackbar lives above the navigator, so it stays after going back.
              showAppSnackBar(
                context,
                message: l10n.stylesHidden(labelName(l10n, labelKey)),
                onUndo: undo,
              );
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, required this.icon});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.md,
        AppSpacing.textSide,
        AppSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}
