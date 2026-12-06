import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/delete/in_list_undo.dart';
import 'package:intl/intl.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/core/selection/selectable_song_list.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/core/shuffle/shuffle_split_button.dart';

import 'filter_sheet.dart';
import 'filter_words.dart';
import 'library_providers.dart';
import 'library_seams.dart';
import 'library_song_row.dart';
import 'song_filter.dart';
import 'song_list_page.dart';
import 'song_sort.dart';
import 'songs_tab_view_model.dart';
import 'songs_toolbar_buttons.dart';
import 'sort_sheet.dart';
import '../../core/shuffle/list_source.dart';

/// The Songs tab's list, for selection mode and the In-list Undo strip.
const Object librarySongsListKey = 'library-songs';

/// Where the In-list Undo strip goes among [entries] (songs and group headers): the index of the
/// entry it sits before, given [songIndex], the index among the songs alone. It goes right after
/// the song above it, or, for the first song, right before that song (under its header).
int? stripEntryIndex(List<SongListEntry> entries, int? songIndex) {
  if (songIndex == null) return null;
  final songAbove = songIndex - 1;
  for (var i = 0; i < entries.length; i++) {
    if (entries[i] case SongEntry(:final indexInSongs)) {
      if (songIndex == 0 && indexInSongs == 0) return i;
      if (indexInSongs == songAbove) return i + 1;
    }
  }
  return songIndex == 0 ? entries.length : null;
}

/// Library › Songs (spec §4.4): count and Shuffle, the sort and Filter
/// buttons, active filter chips, then the songs with group headers.
class SongsTabSliver extends ConsumerWidget {
  const SongsTabSliver({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final view = ref.watch(songsTabProvider);
    return switch (view) {
      AsyncValue(:final value?) => _ready(context, ref, l10n, value),
      AsyncError() => SliverToBoxAdapter(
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
      _ => const SliverToBoxAdapter(child: ListSkeleton()),
    };
  }

  Widget _ready(BuildContext context, WidgetRef ref, AppLocalizations l10n, SongsTabView view) {
    if (view.totalSongCount == 0) {
      return SliverToBoxAdapter(
        child: EmptyState(
          icon: AppIcons.libraryMusic,
          title: l10n.libraryNoMusicTitle,
          message: l10n.libraryNoMusicText,
        ),
      );
    }
    final actions = ref.watch(librarySongActionsProvider);
    final entries = view.entries;
    final undo = ref.watch(inListUndoProvider);
    final stripAt = stripEntryIndex(
      entries,
      SongListWithStrip.of(ref, librarySongsListKey, view.songIdsInOrder).stripIndex,
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _HeaderRow(view: view)),
        const SliverToBoxAdapter(child: _ControlRow()),
        if (view.isFilterActive) const SliverToBoxAdapter(child: _ActiveFilterChips()),
        if (view.isFilterActive && view.shownSongCount == 0)
          SliverToBoxAdapter(
            child: EmptyState(
              icon: AppIcons.filterListOff,
              title: l10n.libraryFilterEmptyTitle,
              message: l10n.libraryFilterEmptyText,
              actions: [
                PillButton(
                  label: l10n.libraryFilterClearFilters,
                  style: PillButtonStyle.tonal,
                  onPressed: () => ref.read(songFilterProvider.notifier).clear(),
                ),
              ],
            ),
          )
        else
          SelectableSongList(
            listKey: librarySongsListKey,
            songIds: view.songIdsInOrder,
            child: SliverList.builder(
              itemCount: entries.length + (stripAt == null ? 0 : 1),
              itemBuilder: (context, itemIndex) {
                if (itemIndex == stripAt) return InListUndoStrip(undo: undo!);
                final index = stripAt != null && itemIndex > stripAt ? itemIndex - 1 : itemIndex;
                return switch (entries[index]) {
                  HeaderEntry(:final header) => _GroupHeader(header: header),
                  SongEntry(:final song, :final indexInSongs) => Builder(
                    builder: (rowContext) => LibrarySongRow(
                      song: song,
                      onTap: () => actions.playSongs(
                        view.songIdsInOrder,
                        startIndex: indexInSongs,
                        source: view.isFilterActive ? ListSource.other : ListSource.library,
                      ),
                      onMore: () => showLibrarySongMenu(rowContext, ref, song),
                    ),
                  ),
                };
              },
            ),
          ),
      ],
    );
  }
}

class _HeaderRow extends ConsumerWidget {
  const _HeaderRow({required this.view});
  final SongsTabView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Without a filter the list is every song, so it shuffles the whole library (user decision
    // 2026-12-05); a filtered list shuffles only the songs shown.
    Future<void> shuffle({bool withOptions = false}) => ref
        .read(librarySongActionsProvider)
        .shuffleSongs(
          context,
          view.songIdsInOrder,
          isWholeLibrary: !view.isFilterActive,
          withOptions: withOptions,
        );
    final countText = view.isFilterActive
        ? l10n.librarySongsShownOf(view.shownSongCount, view.totalSongCount)
        : l10n.songCount(view.totalSongCount);
    // 4 dp under it plus the Sort row's 4 dp tap margin = the design's 8 dp to the Sort button.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.md,
        AppSpacing.listSide,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              countText,
              style: context.appText.rowSubtitle.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          ShuffleSplitButton(
            showsLabel: true,
            onShuffle: view.shownSongCount == 0 ? null : () => shuffle(),
            onOptions: view.shownSongCount == 0 ? null : () => shuffle(withOptions: true),
          ),
        ],
      ),
    );
  }
}

class _ControlRow extends ConsumerWidget {
  const _ControlRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final choice = ref.watch(songSortProvider);
    final isAiOn = ref.watch(aiEnabledProvider);
    final canFilter = isAiOn && (ref.watch(libraryFilterAvailableProvider).value ?? false);
    final pickCount = ref.watch(songFilterProvider.select((s) => s.pickCount));
    final sortLabel = sortChoiceLabel(l10n, choice);
    // The buttons are 40 dp inside 48 dp tap areas; 2 dp under them makes the design's 6 dp.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        0,
        AppSpacing.listSide,
        _controlRowBottom,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        children: [
          Semantics(
            label: l10n.librarySortButtonLabel(sortLabel),
            excludeSemantics: true,
            button: true,
            child: SongsToolbarButton(
              icon: AppIcons.swapVert,
              label: sortLabel,
              showsCaret: true,
              onPressed: () => showSortSheet(context),
            ),
          ),
          if (canFilter)
            Semantics(
              label: pickCount == 0 ? l10n.libraryFilter : l10n.libraryFilterOn(pickCount),
              excludeSemantics: true,
              button: true,
              child: SongsToolbarButton(
                icon: AppIcons.filterList,
                label: l10n.libraryFilter,
                isOn: pickCount > 0,
                badgeCount: pickCount == 0 ? null : pickCount,
                onPressed: () => showFilterSheet(context),
              ),
            ),
        ],
      ),
    );
  }
}

/// Space under the Sort row: the design's 6 dp less the buttons' 4 dp tap margin.
const double _controlRowBottom = 2;

/// Space under the active filters: the design's 10 dp less the chips' 8 dp tap margin.
const double _activeFiltersBottom = 2;

/// The filters that are on, each removable, and "Clear all" with Undo.
class _ActiveFilterChips extends ConsumerWidget {
  const _ActiveFilterChips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selection = ref.watch(songFilterProvider);
    final notifier = ref.read(songFilterProvider.notifier);
    final bounds = ref.watch(libraryTagsProvider.select((tags) => tags.value?.bpmBounds));
    final chips = <(String, VoidCallback)>[
      for (final s in selection.styles) (shortStyleName(s), () => notifier.toggleStyle(s)),
      for (final l in selection.languages)
        (languageName(l, l10n), () => notifier.toggleLanguage(l)),
      for (final v in selection.voices) (v.label(l10n), () => notifier.toggleVoice(v)),
      for (final m in selection.moods) (m.label(l10n), () => notifier.toggleMood(m)),
      for (final t in selection.sounds) (t.label(l10n), () => notifier.toggleSound(t)),
      for (final t in selection.instruments) (t.label(l10n), () => notifier.toggleInstrument(t)),
      if (selection.bpm case final range?)
        (tempoRangeText(l10n, range, bounds ?? const BpmRange(0, 0)), () => notifier.setBpm(null)),
    ];
    // The chips wrap onto more lines instead of scrolling sideways, so every filter and "Clear
    // all" show with the page's side margin (review R2-G05).
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        0,
        AppSpacing.listSide,
        _activeFiltersBottom,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (label, onRemove) in chips)
            ActiveFilterChip(
              label: label,
              removeLabel: l10n.libraryFilterRemove(label),
              onRemove: onRemove,
            ),
          ClearFiltersButton(
            label: l10n.libraryFilterClearAll,
            onPressed: () {
              final before = notifier.clear();
              showAppSnackBar(
                context,
                message: l10n.libraryFiltersCleared,
                onUndo: () => notifier.restore(before),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.header});
  final SongGroupHeader header;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = switch (header) {
      NamedGroupHeader(:final name) => name,
      UnknownArtistHeader() => l10n.unknownArtist,
      UnknownAlbumHeader() => l10n.unknownAlbum,
      NoYearHeader() => l10n.libraryNoYear,
      YearHeader(:final year) => '$year',
      MonthHeader(:final year, :final month) => DateFormat.yMMMM(
        Localizations.localeOf(context).toLanguageTag(),
      ).format(DateTime(year, month)),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        _groupHeaderTop,
        AppSpacing.textSide,
        _groupHeaderBottom,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: context.appText.groupLabel.copyWith(color: context.colors.primary),
        ),
      ),
    );
  }
}

/// Group header ("A", "2024") spacing (design tonal-sort.css `.srt-h`: padding 18 20 6).
const double _groupHeaderTop = 18;
const double _groupHeaderBottom = 6;
