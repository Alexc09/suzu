import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../core/widgets/pill_button.dart';
import '../../data/analysis/analysis_running.dart';
import '../../data/chords/library_progressions.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/logic/song_filter.dart';
import 'filter_parts.dart';
import 'filter_progressions.dart';
import 'filter_rating.dart';
import 'filter_tag_groups.dart';
import 'filter_words.dart';
import 'library_tags.dart';
import 'song_filter_scope.dart';

Future<void> showFilterSheet(BuildContext context, SongFilterScope scope) =>
    showAppBottomSheet<void>(
      context: context,
      builder: (_) => FilterSheet(scope: scope),
    );

/// "Filter songs" (spec §4.28, rules §6.22) for the list of [scope]. What the user knows or set
/// comes first (on playlists Name and Date added, then Rating), then the groups that use the AI's
/// tags, then the chord progressions. Picks apply at once, and the footer says how many songs match.
class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({super.key, required this.scope});

  final SongFilterScope scope;

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  late final TextEditingController _name;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: ref.read(widget.scope.filter).name);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scope = widget.scope;
    ref.listen(scope.filter.select((selection) => selection.name), (_, name) {
      if (_name.text != name) _name.text = name; // Clear all.
    });
    final hasTagGroups = ref.watch(libraryTagFiltersAvailableProvider);
    final songs = ref.watch(scope.songs).value;
    final stars = ref.watch(songRatingsProvider).value;
    final loadedProgressions = ref.watch(libraryProgressionsProvider);
    final selection = activeFilterOf(ref.watch, scope.filter);
    if (hasTagGroups.isLoading && !hasTagGroups.hasValue ||
        loadedProgressions.isLoading && !loadedProgressions.hasValue ||
        songs == null ||
        stars == null) {
      return BottomSheetFrame(
        title: l10n.libraryFilterSheetTitle,
        child: const ListSkeleton(rowCount: 3),
      );
    }
    final tags = hasTagGroups.value ?? false ? ref.watch(libraryTagsProvider).value : null;
    final progressions = loadedProgressions.value ?? LibraryProgressions.none;
    FilterCounts countWith(FilterSelection selection) => countFilterChips(
      songs: songs,
      tagsBySongId: tags?.filterTags ?? const {},
      starsBySongId: stars,
      selection: selection,
      progressions: progressions,
    );
    final counts = countWith(selection);
    final countsWithoutPicks = selection.isEmpty ? counts : countWith(FilterSelection.none);
    final notifier = ref.read(scope.filter.notifier);
    // "The rest join when analysis finishes" is only true while analysis runs or waits for
    // charging.
    final isAnalysing =
        tags != null &&
        songs.any((song) => !tags.filterTags.containsKey(song.id)) &&
        (ref.watch(analysisProgressProvider).value?.isActive ?? false);
    return BottomSheetFrame(
      title: l10n.libraryFilterSheetTitle,
      // It explains how several groups work together.
      subtitle: scope.hasNameAndDate || tags != null || counts.progressionCounts.isNotEmpty
          ? l10n.libraryFilterSheetSubtitle
          : null,
      footer: _Footer(
        selection: selection,
        matchCount: counts.matchCount,
        songCount: songs.length,
        onClear: notifier.clear,
      ),
      child: MinTouchTargetArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isAnalysing) FilterInfoNote(text: l10n.libraryFilterAnalysingNote),
            if (scope.hasNameAndDate) ...[
              SheetGroupLabel(l10n.libraryFilterName),
              FilterSearchBox(
                controller: _name,
                hint: l10n.libraryFilterNameHint,
                semanticLabel: l10n.libraryFilterNameLabel,
                onChanged: notifier.setName,
              ),
              SheetGroupLabel(l10n.librarySortDateAdded),
              _AddedChips(
                selection: selection,
                counts: counts.addedCounts,
                mostCounts: countsWithoutPicks.addedCounts,
                notifier: notifier,
              ),
            ],
            FilterRatingPicker(
              minStars: selection.minStars,
              counts: counts,
              onTapStar: notifier.tapStar,
              onClear: notifier.clearStars,
            ),
            if (tags != null)
              FilterTagGroups(
                tags: tags,
                selection: selection,
                counts: counts,
                countsWithoutPicks: countsWithoutPicks,
                notifier: notifier,
              ),
            FilterProgressionGroup(
              selection: selection,
              counts: counts,
              countsWithoutPicks: countsWithoutPicks,
              progressions: progressions,
              notifier: notifier,
              isInPlaylist: scope.hasNameAndDate,
            ),
          ],
        ),
      ),
    );
  }
}

/// "Any time", then each year the list has songs from.
class _AddedChips extends ConsumerWidget {
  const _AddedChips({
    required this.selection,
    required this.counts,
    required this.mostCounts,
    required this.notifier,
  });

  final FilterSelection selection;
  final Map<AddedYear, int> counts;
  final Map<AddedYear, int> mostCounts;
  final SongFilterNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final thisYear = ref.watch(clockProvider).now().year;
    return FilterChipWrap(
      children: [
        SteadyFilterChip(
          label: l10n.libraryFilterAnyTime,
          isSelected: selection.addedYears.isEmpty,
          onSelected: notifier.clearAddedYears,
        ),
        for (final MapEntry(key: year, value: count) in counts.entries)
          FilterCountChip(
            label: year.label(l10n, thisYear: thisYear),
            count: count,
            mostCount: mostCounts[year] ?? 0,
            isSelected: selection.addedYears.contains(year),
            onTap: () => notifier.toggleAddedYear(year),
          ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.selection,
    required this.matchCount,
    required this.songCount,
    required this.onClear,
  });

  final FilterSelection selection;
  final int matchCount;
  final int songCount;
  final VoidCallback onClear;

  /// With larger text the two may not fit side by side.
  static const double _oneLineMaxScale = 1.15;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasPicks = !selection.isEmpty;
    final showLabel = !hasPicks
        ? l10n.libraryFilterShowAll(songCount)
        : matchCount > 0
        ? l10n.libraryFilterShow(matchCount)
        : l10n.libraryFilterNoMatch;
    final clear = PillButton(
      label: l10n.libraryFilterClearAll,
      style: PillButtonStyle.tonal,
      onPressed: hasPicks ? onClear : null,
    );
    final show = PillButton(
      label: showLabel,
      onPressed: hasPicks && matchCount == 0 ? null : () => Navigator.of(context).pop(),
    );
    if (MediaQuery.textScalerOf(context).scale(1) > _oneLineMaxScale) {
      return SheetActions(children: [clear, show]);
    }
    return Row(
      children: [
        clear,
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: show),
      ],
    );
  }
}
