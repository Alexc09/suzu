import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/widgets/soft_buttons.dart';
import 'package:music_player/core/delete/delete_songs_seam.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';
import 'package:music_player/core/song_file/song_file_menu.dart';
import 'package:music_player/data/queries/library_song.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/double_tap_guard.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/app_menu.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/core/shuffle/shuffle_split_button.dart';

import 'label_row.dart';
import 'styles_analysis_card.dart';
import 'style_song.dart';
import 'styles_providers.dart';
import 'styles_state.dart';
import '../../core/navigation/list_place.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/widgets/own_route.dart';

/// Label page sizes from the design (tonal-app.css `.large-sub`, `.sec-title`, `.why`;
/// tonal-styles.css `.sty-actions`, `.sty-pinchip`, `.sty-tip`, `.sty-removed`).
abstract final class _PageSizes {
  static const EdgeInsetsDirectional actionsPadding = EdgeInsetsDirectional.fromSTEB(20, 0, 16, 4);
  static const double pinChipHeight = SoftButtonSizes.headHeight;
  static const double pinChipSide = 16;
  static const double pinChipPinnedStart = 12;
  static const double pinChipIcon = 18;
  static const double pinChipGap = 6;
  static const EdgeInsets tipMargin = EdgeInsets.fromLTRB(16, 4, 16, 8);
  static const EdgeInsets tipPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
  static const double tipRadius = 12;
  static const double noteIcon = 18;
  static const double noteGap = 10;
  static const double removedTop = 12;
  static const double removedLineOpacity = 0.55;
  static const EdgeInsets removedTitlePadding = EdgeInsets.fromLTRB(20, 20, 20, 12);
  static const EdgeInsets whyPadding = EdgeInsets.fromLTRB(24, 12, 24, 4);
}

void openLabelPage(BuildContext context, LabelKey key) {
  Navigator.of(context).push(labelRoute(key));
}

/// The page of a style, language, mood or instrument. Every way to open one goes through this: the
/// route carries its [ListPlace].
Route<void> labelRoute(LabelKey key) => MaterialPageRoute<void>(
  settings: RouteSettings(arguments: ListPlace(labelSourceOf(key.kind), key.label)),
  builder: (_) => LabelPage(labelKey: key),
);

/// A style or language page (spec §4.5): title, "Pop · 84 songs", the Pin chip, Shuffle and Play
/// (right-most, as on every list page), the info line, the songs, and the songs the user took out.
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
      menuEntries: [
        if (state.value case final loaded? when loaded.hasAnalysisStarted)
          ..._menuEntries(context, ref, l10n, loaded),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: LargePageTitle(
            name,
            subtitle: switch (state.value) {
              final loaded? when loaded.hasAnalysisStarted => labelMetaText(
                l10n,
                labelKey,
                loaded.songIdsOf(labelKey).length,
                isAnalysing: ref.watch(isAnalysisRunningProvider),
              ),
              _ => null,
            },
          ),
        ),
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

  List<AppMenuEntry> _menuEntries(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    StylesState state,
  ) {
    final actions = ref.read(stylesActionsProvider);
    return [
      AppMenuItem(
        icon: AppIcons.pushPin,
        label: state.isPinned(labelKey) ? l10n.stylesUnpinFromStyles : l10n.stylesPinToStyles,
        onSelected: () => actions.togglePin(labelKey),
      ),
      AppMenuItem(
        icon: AppIcons.visibilityOff,
        label: l10n.stylesHideLabel,
        onSelected: () async {
          final undo = await actions.hide(labelKey);
          if (!context.mounted) return;
          // The snackbar lives above the navigator, so it stays after going back.
          showAppSnackBar(
            context,
            message: l10n.stylesHidden(labelName(l10n, labelKey)),
            onUndo: undo,
          );
          closeOwnRoute(context);
        },
      ),
    ];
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
    // The heading's number, the tip and the empty page all go by these rows, so they always agree.
    final removedSongs =
        ref.watch(styleSongsProvider(StyleSongIds([for (final r in removed) r.songId]))).value ??
        const <LibrarySong>[];
    final shownSongs = songs.value ?? const <LibrarySong>[];
    final shownIds = [for (final s in shownSongs) s.id];
    final withStrip = SongListWithStrip.of(ref, listKey, shownIds);
    final undo = ref.watch(inListUndoProvider);
    final actions = ref.read(stylesSongActionsProvider);
    final name = labelName(l10n, labelKey);
    final isAnalysing = ref.watch(isAnalysisRunningProvider);

    return [
      SliverToBoxAdapter(
        child: _ActionsRow(labelKey: labelKey, state: state, songIds: shownIds),
      ),
      const SliverToBoxAdapter(child: StylesAnalysisCard()),
      if (removedSongs.isEmpty && songIds.isNotEmpty)
        SliverToBoxAdapter(child: _TipCard(text: l10n.stylesTip(name))),
      if (songs.isLoading && songs.value == null)
        const SliverToBoxAdapter(child: ListSkeleton())
      else if (shownSongs.isEmpty)
        SliverToBoxAdapter(
          child: EmptyState(
            icon: AppIcons.graphicEq,
            title: isAnalysing ? l10n.stylesEmptyYet : l10n.stylesEmptyNow,
            message: removedSongs.isEmpty ? null : l10n.stylesEmptyText,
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
                    source: _sourceOf(labelKey),
                    listKey: labelKey.label,
                  ),
                  onMore: () => _showSongMenu(rowContext, ref, song),
                ),
              );
            },
          ),
        ),
      if (removedSongs.isNotEmpty) ...[
        SliverToBoxAdapter(child: _RemovedHeading(count: removedSongs.length)),
        SliverList.builder(
          itemCount: removedSongs.length,
          itemBuilder: (context, index) {
            final song = removedSongs[index];
            final fix = removed.firstWhere((r) => r.songId == song.id);
            return RemovedSongRow(
              song: song,
              subtitle: l10n.stylesYouSaidNot(name),
              action: PillButton(
                label: l10n.stylesPutBack,
                style: PillButtonStyle.outline,
                isSmall: true,
                onPressed: () async {
                  DoubleTapGuard.ignoreSecondTap(context);
                  await ref.read(stylesActionsProvider).putBack(fix);
                  if (context.mounted) {
                    showAppSnackBar(context, message: l10n.stylesPutBackIn(name));
                  }
                },
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: _Note(icon: AppIcons.lockIcon, text: l10n.stylesChangesStay),
        ),
      ],
    ];
  }

  /// The song menu on a style page (spec §3): Not K-pop, then the Library's song menu (Play next ·
  /// Add to end of queue · Add to playlist… · Go to album · Go to artist · Edit tags · Delete
  /// from phone), in the shared menu that opens on the top navigator. Items whose action the app
  /// has not wired in, and Go to items for unknown tags, are left out.
  Future<void> _showSongMenu(BuildContext rowContext, WidgetRef ref, LibrarySong song) {
    final l10n = AppLocalizations.of(rowContext);
    final songActions = ref.read(stylesSongActionsProvider);
    final name = labelName(l10n, labelKey);
    final deleteSongs = ref.read(deleteSongsProvider);
    final place = SelectableSongList.readPlaceOf(rowContext);
    final addToPlaylist = songActions.addToPlaylist;
    final openAlbum = songActions.openAlbum;
    final openArtist = songActions.openArtist;
    final editTags = songActions.editTags;
    final trimSong = songActions.trimSong;
    void whileMounted(void Function() action) {
      if (rowContext.mounted) action();
    }

    return showRowMenu(rowContext, [
      AppMenuItem(
        icon: AppIcons.block,
        label: l10n.stylesNotLabel(name),
        onSelected: () async {
          final undo = await ref.read(stylesActionsProvider).removeSong(song.id, labelKey);
          if (rowContext.mounted) {
            showAppSnackBar(rowContext, message: l10n.stylesRemovedFrom(name), onUndo: undo);
          }
        },
      ),
      AppMenuItem(
        icon: AppIcons.playlistPlay,
        label: l10n.libraryPlayNext,
        onSelected: () => songActions.playNext([song.id]),
      ),
      AppMenuItem(
        icon: AppIcons.queueMusic,
        label: l10n.libraryAddToEndOfQueue,
        onSelected: () => songActions.addToEndOfQueue([song.id]),
      ),
      if (addToPlaylist != null)
        AppMenuItem(
          icon: AppIcons.playlistAdd,
          label: l10n.libraryAddToPlaylist,
          onSelected: () => whileMounted(() => addToPlaylist(rowContext, [song.id])),
        ),
      if (openAlbum != null && !songActions.isUnknownAlbum(song.album))
        AppMenuItem(
          icon: AppIcons.album,
          label: l10n.libraryGoToAlbum,
          onSelected: () => whileMounted(() => openAlbum(rowContext, song.album.trim())),
        ),
      if (openArtist != null && !songActions.isUnknownArtist(song.artist))
        AppMenuItem(
          icon: AppIcons.person,
          label: l10n.libraryGoToArtist,
          onSelected: () => whileMounted(() => openArtist(rowContext, song.artist.trim())),
        ),
      if (editTags != null)
        AppMenuItem(
          icon: AppIcons.edit,
          label: l10n.tagEditorMenuItem,
          onSelected: () => whileMounted(() => editTags(rowContext, [song.id])),
        ),
      if (trimSong != null)
        AppMenuItem(
          icon: AppIcons.contentCut,
          label: l10n.trimSongMenu,
          onSelected: () => whileMounted(() => trimSong(rowContext, song.id)),
        ),
      ?songFileMenuItem(rowContext, ref.read(songFileMenuProvider), song.id),
      AppMenuItem(
        icon: AppIcons.delete,
        label: l10n.deleteFromPhone,
        onSelected: () => whileMounted(() => deleteSongs(rowContext, [song.id], place: place)),
      ),
    ]);
  }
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
          source: _sourceOf(labelKey),
          listKey: labelKey.label,
        );
    return Padding(
      padding: _PageSizes.actionsPadding,
      // On two lines at a large text size.
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          _PinChip(isPinned: isPinned, onTap: () => actions.togglePin(labelKey)),
          ShuffleSplitButton(
            onShuffle: songIds.isEmpty ? null : () => shuffle(),
            onOptions: songIds.isEmpty ? null : () => shuffle(withOptions: true),
          ),
          PillButton(
            label: l10n.play,
            icon: AppIcons.playArrow,
            isIconFilled: true,
            isSoft: true,
            onPressed: songIds.isEmpty
                ? null
                : () => ref
                      .read(stylesSongActionsProvider)
                      .playSongs(
                        songIds,
                        listName: labelName(l10n, labelKey),
                        source: _sourceOf(labelKey),
                        listKey: labelKey.label,
                      ),
          ),
        ],
      ),
    );
  }
}

/// The Pin chip: an outlined button as high as Shuffle and Play, "Pin", or filled "✓ Pinned".
class _PinChip extends StatelessWidget {
  const _PinChip({required this.isPinned, required this.onTap});

  final bool isPinned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textColor = isPinned ? colors.onSecondaryContainer : colors.onSurface;
    return Semantics(
      button: true,
      toggled: isPinned,
      label: l10n.stylesPin,
      excludeSemantics: true,
      child: SizedBox(
        height: AppSizes.minTouchTarget,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(SoftButtonSizes.radius),
          child: Center(
            widthFactor: 1,
            child: Container(
              height: _PageSizes.pinChipHeight,
              padding: EdgeInsetsDirectional.only(
                start: isPinned ? _PageSizes.pinChipPinnedStart : _PageSizes.pinChipSide,
                end: _PageSizes.pinChipSide,
              ),
              decoration: ShapeDecoration(
                color: isPinned ? colors.secondaryContainer : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SoftButtonSizes.radius),
                  side: isPinned ? BorderSide.none : BorderSide(color: colors.outline),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isPinned) ...[
                    Icon(AppIcons.check, size: _PageSizes.pinChipIcon, color: textColor),
                    const SizedBox(width: _PageSizes.pinChipGap),
                  ],
                  Text(
                    isPinned ? l10n.stylesPinned : l10n.stylesPin,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: textColor),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Wrong song here? Tap ⋮ next to it, then “Not K-pop”." in a tinted card.
class _TipCard extends StatelessWidget {
  const _TipCard({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: _PageSizes.tipMargin,
      padding: _PageSizes.tipPadding,
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(_PageSizes.tipRadius),
      ),
      child: Row(
        children: [
          Icon(AppIcons.touchApp, size: _PageSizes.noteIcon, color: colors.primary),
          const SizedBox(width: _PageSizes.noteGap),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: colors.onSurfaceVariant)),
          ),
        ],
      ),
    );
  }
}

/// "Removed by you  2 songs" under a thin line.
class _RemovedHeading extends StatelessWidget {
  const _RemovedHeading({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: _PageSizes.removedTop),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.outline.withValues(alpha: _PageSizes.removedLineOpacity)),
        ),
      ),
      padding: _PageSizes.removedTitlePadding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.stylesRemovedByYou,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: colors.onSurface),
              ),
            ),
          ),
          Text(
            l10n.songCount(count),
            style: context.appText.tagChip.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// "Your changes stay. A new analysis never undoes them." with its lock.
class _Note extends StatelessWidget {
  const _Note({required this.text, required this.icon});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: _PageSizes.whyPadding,
      child: Row(
        children: [
          Icon(icon, size: _PageSizes.noteIcon, color: color),
          const SizedBox(width: _PageSizes.noteGap),
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// What the shuffle snackbar calls a label's list.
ListSource _sourceOf(LabelKey key) => labelSourceOf(key.kind);

ListSource labelSourceOf(LabelKind kind) => switch (kind) {
  LabelKind.style => ListSource.style,
  LabelKind.language => ListSource.language,
  LabelKind.mood => ListSource.mood,
  LabelKind.instrument => ListSource.instrument,
};

/// The kind of label that plays as [source], or null for any other kind of list.
LabelKind? labelKindOf(ListSource source) => switch (source) {
  ListSource.style => LabelKind.style,
  ListSource.language => LabelKind.language,
  ListSource.mood => LabelKind.mood,
  ListSource.instrument => LabelKind.instrument,
  _ => null,
};
