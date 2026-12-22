import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../data/chords/library_progressions.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/logic/song_filter.dart';
import '../../data/providers.dart' show knownProgressionsProvider;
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
    required this.progressions,
    required this.notifier,
    required this.isInPlaylist,
  });

  final FilterSelection selection;
  final FilterCounts counts;

  /// Of the whole library, also in a playlist.
  final LibraryProgressions progressions;
  final SongFilterNotifier notifier;

  /// The list is a playlist, not the whole library.
  final bool isInPlaylist;

  @override
  ConsumerState<FilterProgressionGroup> createState() => _FilterProgressionGroupState();
}

class _FilterProgressionGroupState extends ConsumerState<FilterProgressionGroup> {
  /// In the order they first showed, so a chip never moves when one is picked. New ones, worked out while the
  /// sheet is open, come after them.
  final List<String> _shown = [];

  void _addNew(Map<String, int> counts, String Function(String name) lineOf) {
    final added = [
      // A picked one stays, so it can be taken off, also when its last song is gone.
      for (final name in {...counts.keys, ...widget.selection.progressions})
        if (!_shown.contains(name)) name,
    ];
    added.sort((a, b) {
      final byCount = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
      return byCount != 0 ? byCount : lineOf(a).compareTo(lineOf(b));
    });
    _shown.addAll(added);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final FilterProgressionGroup(:selection, :counts, :progressions, :notifier, :isInPlaylist) =
        widget;
    final known = ref.watch(knownProgressionsProvider);
    String lineOf(String name) => progressionLine(l10n, name, known);
    _addNew(counts.progressionCounts, lineOf);
    final message = progressionStateMessage(
      l10n,
      songsWithChordsCount: counts.songsWithChordsCount,
      hasProgressions: _shown.isNotEmpty,
      waitingSongCount: progressions.waitingSongIds.length,
      hasFailed: ref.watch(hasProgressionsFailedProvider),
      isInPlaylist: isInPlaylist,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetGroupLabel(l10n.chordProgression),
        FilterChipWrap(
          note:
              message ??
              progressionSongsNote(l10n, counts.songsWithChordsCount, isInPlaylist: isInPlaylist),
          children: [
            for (final name in _shown)
              FilterCountChip(
                label: lineOf(name),
                count: counts.progressionCounts[name] ?? 0,
                isSelected: selection.progressions.contains(name),
                onTap: () => notifier.toggleProgression(name),
              ),
          ],
        ),
      ],
    );
  }
}
