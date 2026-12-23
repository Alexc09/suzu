import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../data/chords/library_progressions.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../data/logic/song_filter.dart';
import 'filter_parts.dart';
import 'progression_words.dart';
import 'song_filter_scope.dart';

/// The group "Chord progression" of Filter songs: the named progressions that songs of the list have,
/// and how many of its songs have chords at all.
class FilterProgressionGroup extends ConsumerStatefulWidget {
  const FilterProgressionGroup({
    super.key,
    required this.selection,
    required this.counts,
    required this.countsWithoutPicks,
    required this.progressions,
    required this.notifier,
    required this.isInPlaylist,
  });

  final FilterSelection selection;
  final FilterCounts counts;
  final FilterCounts countsWithoutPicks;

  /// Of the whole library, also in a playlist.
  final LibraryProgressions progressions;
  final SongFilterNotifier notifier;

  /// The list is a playlist, not the whole library.
  final bool isInPlaylist;

  @override
  ConsumerState<FilterProgressionGroup> createState() => _FilterProgressionGroupState();
}

class _FilterProgressionGroupState extends ConsumerState<FilterProgressionGroup> {
  final ProgressionOrder _order = ProgressionOrder();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final FilterProgressionGroup(:selection, :counts, :progressions, :notifier, :isInPlaylist) =
        widget;
    final known = ref.watch(allProgressionsProvider);
    String lineOf(String name) => progressionLine(l10n, name, known);
    final shown = _order.withNew(
      // A picked one stays, so it can be taken off, also when its last song is gone.
      [...counts.progressionCounts.keys, ...selection.progressions],
      all: known,
      songCounts: progressions.songCountsByName,
      lineOf: lineOf,
    );
    final message = progressionStateMessage(
      l10n,
      songsWithChordsCount: counts.songsWithChordsCount,
      hasProgressions: shown.isNotEmpty,
      waitingSongCount: progressions.waitingSongIds.length,
      hasFailed: ref.watch(hasProgressionsFailedProvider),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetGroupLabel(l10n.chordProgression),
        FilterInfoNote(
          text: progressionSongsNote(l10n, counts.songsWithChordsCount, isInPlaylist: isInPlaylist),
        ),
        FilterChipWrap(
          note: message,
          children: [
            for (final name in shown)
              FilterCountChip(
                label: lineOf(name),
                spokenLabel: spokenProgressionLine(l10n, name, known),
                count: counts.progressionCounts[name] ?? 0,
                mostCount: widget.countsWithoutPicks.progressionCounts[name] ?? 0,
                isSelected: selection.progressions.contains(name),
                onTap: () => notifier.toggleProgression(name),
              ),
          ],
        ),
      ],
    );
  }
}
