import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_icons.dart';
import '../../data/chords/library_progressions.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../data/logic/song_filter.dart';
import 'filter_parts.dart';
import 'progression_pages.dart';
import 'progression_words.dart';
import 'song_filter_scope.dart';

/// The group "Chord progression" of Filter songs: the user's own progressions, those that songs of the
/// list have, and how many of its songs have chords at all.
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

  /// `.flt-prog-edit { min-height: 44px; margin: 0 24px 8px }`, its icon under the chips' edge.
  static const EdgeInsets _linkMargin = EdgeInsets.fromLTRB(
    FilterSizes.side - FilterLink.sidePadding,
    6,
    FilterSizes.side - FilterLink.sidePadding,
    14,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final FilterProgressionGroup(:selection, :counts, :progressions, :notifier, :isInPlaylist) =
        widget;
    final known = ref.watch(allProgressionsProvider);
    String lineOf(String name) => progressionLine(l10n, name, known);
    final own = {
      for (final progression in known)
        if (progression.isOwn) progression.name,
    };
    final shown = _order.withNew(
      // A picked one stays, so it can be taken off, also when its last song is gone.
      [
        for (final name in counts.progressionCounts.keys)
          if (!isDeletedProgression(name, known)) name,
        ...selection.progressions,
      ],
      all: known,
      songCounts: progressions.songCountsByName,
      lineOf: lineOf,
    );
    final message = progressionStateMessage(
      l10n,
      songsWithChordsCount: counts.songsWithChordsCount,
      hasProgressions: shown.any((name) => !own.contains(name)),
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
                isYours: own.contains(name),
                count: isSongCountKnown(name, progressions, known)
                    ? counts.progressionCounts[name] ?? 0
                    : null,
                mostCount: widget.countsWithoutPicks.progressionCounts[name] ?? 0,
                isSelected: selection.progressions.contains(name),
                onTap: () => notifier.toggleProgression(name),
              ),
          ],
        ),
        Padding(
          padding: _linkMargin,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilterLink(
              icon: AppIcons.edit,
              label: l10n.progressionEditOwnAll,
              onPressed: () => ref.read(progressionPagesProvider).openAll(context),
            ),
          ),
        ),
      ],
    );
  }
}
