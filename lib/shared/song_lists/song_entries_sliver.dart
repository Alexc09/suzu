import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/delete/in_list_undo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/long_sliver_list.dart';
import '../../data/logic/song_sort.dart';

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

/// A sorted song list: its rows and group headers, selectable, with the In-list Undo strip where
/// a deleted song was.
class SongEntriesSliver extends ConsumerWidget {
  const SongEntriesSliver({
    super.key,
    required this.listKey,
    required this.entries,
    required this.songIds,
    required this.rowBuilder,
    this.rowKey,
    this.sliverBuilder = _plainList,
  });

  /// Tells this list apart for selection mode and the strip.
  final Object listKey;
  final List<SongListEntry> entries;

  /// The songs of [entries], in their order.
  final List<int> songIds;
  final Widget Function(SongEntry entry) rowBuilder;

  /// Tells a row apart from all others, so it keeps its state when the order changes. For a list
  /// whose songs can be moved.
  final Key Function(SongEntry entry)? rowKey;

  /// The list itself, for one that draws its rows in its own way.
  final Widget Function(SliverChildDelegate rows) sliverBuilder;

  static Widget _plainList(SliverChildDelegate rows) => LongSliverList(delegate: rows);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final undo = ref.watch(inListUndoProvider);
    final stripAt = stripEntryIndex(entries, inListUndoIndex(undo, listKey, songIds));
    final rowKey = this.rowKey;
    final indexOfRow = rowKey == null
        ? null
        : {
            for (final (index, entry) in entries.indexed)
              if (entry is SongEntry)
                rowKey(entry): stripAt != null && index >= stripAt ? index + 1 : index,
          };
    return SelectableSongList(
      listKey: listKey,
      songIds: songIds,
      child: sliverBuilder(
        SliverChildBuilderDelegate(
          childCount: entries.length + (stripAt == null ? 0 : 1),
          findChildIndexCallback: indexOfRow == null ? null : (key) => indexOfRow[key],
          (context, itemIndex) {
            if (itemIndex == stripAt) return InListUndoStrip(undo: undo!);
            final index = stripAt != null && itemIndex > stripAt ? itemIndex - 1 : itemIndex;
            return switch (entries[index]) {
              HeaderEntry(:final header) => _GroupHeader(header: header),
              final SongEntry entry when rowKey != null => KeyedSubtree(
                key: rowKey(entry),
                child: rowBuilder(entry),
              ),
              final SongEntry entry => rowBuilder(entry),
            };
          },
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  const _GroupHeader({required this.header});
  final SongGroupHeader header;

  /// Design tonal-sort.css `.srt-h`.
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    18,
    AppSpacing.textSide,
    6,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = switch (header) {
      NamedGroupHeader(:final name) => name,
      UnknownArtistHeader() => l10n.unknownArtist,
      UnknownAlbumHeader() => l10n.unknownAlbum,
      NoYearHeader() => l10n.libraryNoYear,
      YearHeader(:final year) => '$year',
      // Many languages write months with a small letter, but not at the start of a title.
      MonthHeader(:final year, :final month) => toBeginningOfSentenceCase(
        DateFormat.yMMMM(
          Localizations.localeOf(context).toLanguageTag(),
        ).format(DateTime(year, month)),
      ),
    };
    return Padding(
      padding: _padding,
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
