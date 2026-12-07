import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:music_player/core/glass/glass.dart';
import '../../data/analysis/analysis_running.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/language_name.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/theme/app_typography.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/logic/labels.dart';
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/data/providers.dart' show tuningProvider;

import 'filter_rating.dart';
import 'filter_words.dart';
import 'library_providers.dart';
import 'song_filter.dart';
import 'songs_tab_view_model.dart';
import 'style_chip_order.dart';

/// Style chips shown with an empty search, and at most while typing
/// (spec §4.28).
const int _biggestStylesShown = 12;
const int _maxStyleMatchesShown = 30;

/// Filter sheet sizes from the design (tonal-sort.css `.flt-*`, tonal-app.css `.chip`).
abstract final class _FilterSizes {
  /// Side margin of the chips, the style search, the notes and the tempo block.
  static const double side = AppSpacing.textSide;
  static const double searchHeight = 44;
  static const double searchSidePadding = 14;
  static const double searchIcon = 20;
  static const double searchBottom = 10;
  static const double noteTop = 2;
  static const double tempoTopMinHeight = 32;

  /// A chip's 14 dp sides: Flutter adds 8 dp around the label.
  static const double chipPadding = 6;

  /// Between a chip's name and its small count (the design's 6 dp gap plus 2 dp margin).
  static const double countGap = AppSpacing.sm;
}

Future<void> showFilterSheet(BuildContext context) =>
    showAppBottomSheet<void>(context: context, builder: (_) => const FilterSheet());

/// "Filter songs" (spec §4.28, rules §6.22): the rating's stars, then style, language, voice, mood,
/// instrument and tempo chips with live counts (only with AI tags), and a footer that says how many
/// songs match.
class FilterSheet extends ConsumerStatefulWidget {
  const FilterSheet({super.key});

  @override
  ConsumerState<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<FilterSheet> {
  final _styleQuery = TextEditingController();

  /// The Style chips with an empty search, set once the tags load (see [styleChipsAtOpen]).
  List<String>? _styleChipsAtOpen;

  /// The Language chips' order, set once the tags load, so a chip never moves when a style or
  /// another chip is picked; only the counts change (review R2-G03).
  List<String>? _languagesAtOpen;

  @override
  void dispose() {
    _styleQuery.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasTagGroups = ref.watch(libraryTagFiltersAvailableProvider);
    final songs = ref.watch(librarySongsProvider);
    final stars = ref.watch(songRatingsProvider);
    final selection = ref.watch(activeSongFilterProvider);
    if (hasTagGroups.isLoading && !hasTagGroups.hasValue || !songs.hasValue || !stars.hasValue) {
      return BottomSheetFrame(
        title: l10n.libraryFilterSheetTitle,
        child: const ListSkeleton(rowCount: 3),
      );
    }
    final tags = hasTagGroups.value ?? false ? ref.watch(libraryTagsProvider).value : null;
    return _content(
      context,
      l10n,
      tags: tags,
      selection: selection,
      songCount: songs.requireValue.length,
      counts: countFilterChips(
        songIds: [for (final song in songs.requireValue) song.id],
        tagsBySongId: tags?.filterTags ?? const {},
        starsBySongId: stars.requireValue,
        selection: selection,
      ),
    );
  }

  /// [tags] null: only the rating can be picked.
  Widget _content(
    BuildContext context,
    AppLocalizations l10n, {
    required LibraryTags? tags,
    required FilterSelection selection,
    required int songCount,
    required FilterCounts counts,
  }) {
    final notifier = ref.read(songFilterProvider.notifier);
    // "The rest join when analysis finishes" is only true while analysis runs or waits for
    // charging.
    final isAnalysing =
        tags != null &&
        tags.analysedSongCount < songCount &&
        (ref.watch(analysisProgressProvider).value?.isActive ?? false);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          // The footer keeps clear of the bottom bars; the frame's own bottom space would sit
          // between the chips and the footer as an empty band (review R1-B05).
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: BottomSheetFrame(
              title: l10n.libraryFilterSheetTitle,
              // It explains how several groups work together.
              subtitle: tags == null ? null : l10n.libraryFilterSheetSubtitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isAnalysing)
                    _Note(icon: AppIcons.info, text: l10n.libraryFilterAnalysingNote),
                  _GroupLabel(l10n.libraryFilterRating),
                  FilterRatingPicker(
                    minStars: selection.minStars,
                    counts: counts,
                    onTapStar: notifier.tapStar,
                    onClear: notifier.clearStars,
                  ),
                  if (tags != null) ..._tagGroups(l10n, tags, selection, counts),
                ],
              ),
            ),
          ),
        ),
        _Footer(selection: selection, matchCount: counts.matchCount, songCount: songCount),
      ],
    );
  }

  /// The groups that use the AI's tags.
  List<Widget> _tagGroups(
    AppLocalizations l10n,
    LibraryTags tags,
    FilterSelection selection,
    FilterCounts counts,
  ) {
    final notifier = ref.read(songFilterProvider.notifier);
    final chipsAtOpen = _styleChipsAtOpen ??= styleChipsAtOpen(
      allStyles: [for (final c in tags.labels.styleCounts) c.label],
      counts: counts.styleCounts,
      picked: selection.styles,
      biggestCount: _biggestStylesShown,
    );
    return [
      _GroupLabel(l10n.libraryFilterStyle),
      _StyleChips(
        query: _styleQuery,
        labels: tags.labels,
        chipsAtOpen: chipsAtOpen,
        counts: counts.styleCounts,
        selection: selection,
        onToggle: notifier.toggleStyle,
        onQueryChanged: () => setState(() {}),
      ),
      _GroupLabel(l10n.libraryFilterLanguage),
      _ChipWrap(
        children: [
          for (final language in _languagesAtOpen ??= _languagesByCount(
            counts.languageCounts,
            tags.labels,
            l10n,
          ))
            _CountChip(
              label: languageName(language, l10n),
              count: counts.languageCounts[language] ?? 0,
              isSelected: selection.languages.contains(language),
              onTap: () => notifier.toggleLanguage(language),
            ),
        ],
      ),
      _GroupLabel(l10n.libraryFilterVoice),
      _ChipWrap(
        children: [
          for (final voice in SongVoice.values)
            _CountChip(
              label: voice.label(l10n),
              count: counts.voiceCounts[voice]!,
              isSelected: selection.voices.contains(voice),
              onTap: () => notifier.toggleVoice(voice),
            ),
        ],
      ),
      _GroupLabel(l10n.libraryFilterMood),
      _ChipWrap(
        children: [
          for (final mood in SongMood.values)
            _CountChip(
              label: mood.label(l10n),
              count: counts.moodCounts[mood]!,
              isSelected: selection.moods.contains(mood),
              onTap: () => notifier.toggleMood(mood),
            ),
        ],
      ),
      _GroupLabel(l10n.libraryFilterInstruments),
      _ChipWrap(
        children: [
          for (final tag in InstrumentTag.values)
            _CountChip(
              label: tag.label(l10n),
              count: counts.instrumentCounts[tag]!,
              isSelected: selection.instruments.contains(tag),
              onTap: () => notifier.toggleInstrument(tag),
            ),
        ],
      ),
      if (tags.bpmBounds case final bounds?) ...[
        _GroupLabel(l10n.libraryFilterTempo),
        _TempoPicker(bounds: bounds, selected: selection.bpm, notifier: notifier),
      ],
    ];
  }

  /// Every language any song shows, most songs (with the picks at open) first.
  List<String> _languagesByCount(
    Map<String, int> counts,
    LibraryLabels labels,
    AppLocalizations l10n,
  ) {
    final languages = [for (final c in labels.languageCounts) c.label];
    return languages..sort((a, b) {
      final byCount = (counts[b] ?? 0).compareTo(counts[a] ?? 0);
      return byCount != 0 ? byCount : languageName(a, l10n).compareTo(languageName(b, l10n));
    });
  }
}

class _StyleChips extends StatelessWidget {
  const _StyleChips({
    required this.query,
    required this.labels,
    required this.chipsAtOpen,
    required this.counts,
    required this.selection,
    required this.onToggle,
    required this.onQueryChanged,
  });

  final TextEditingController query;
  final LibraryLabels labels;
  final List<String> chipsAtOpen;
  final Map<String, int> counts;
  final FilterSelection selection;
  final void Function(String label) onToggle;
  final VoidCallback onQueryChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final allStyles = [for (final c in labels.styleCounts) c.label];
    final typed = query.text.trim();
    List<String> shown;
    String? note;
    if (typed.isEmpty) {
      shown = chipsAtOpen;
      note = l10n.libraryFilterStyleNote(
        min(_biggestStylesShown, allStyles.length),
        allStyles.length,
      );
    } else {
      // Picked styles stay among the matches, so picking one does not move it.
      final index = SearchIndex([
        for (final style in allStyles)
          SearchItem(
            kind: SearchKind.label,
            key: style,
            text: shortStyleName(style),
            count: counts[style] ?? 0,
          ),
      ]);
      final hits = [for (final hit in index.search(typed)) hit.item.key];
      shown = hits.take(_maxStyleMatchesShown).toList();
      if (hits.isEmpty) {
        note = l10n.libraryFilterNoStyle(typed);
      } else if (hits.length > _maxStyleMatchesShown) {
        note = l10n.libraryFilterKeepTyping;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            _FilterSizes.side,
            0,
            _FilterSizes.side,
            _FilterSizes.searchBottom,
          ),
          // One node named by the hint: the bar's own tap area has no label (R1-D01 made it
          // show when the sheet grows with the screen).
          child: MergeSemantics(
            child: SearchBar(
              controller: query,
              hintText: l10n.libraryFilterFindStyle,
              leading: const Icon(AppIcons.search, size: _FilterSizes.searchIcon),
              elevation: const WidgetStatePropertyAll(0),
              padding: const WidgetStatePropertyAll(
                EdgeInsets.symmetric(horizontal: _FilterSizes.searchSidePadding),
              ),
              constraints: const BoxConstraints(
                minHeight: _FilterSizes.searchHeight,
                maxHeight: _FilterSizes.searchHeight,
              ),
              onChanged: (_) => onQueryChanged(),
            ),
          ),
        ),
        _ChipWrap(
          children: [
            for (final style in styleChipsShown(shown, selection.styles))
              _CountChip(
                label: shortStyleName(style),
                count: counts[style] ?? 0,
                isSelected: selection.styles.contains(style),
                onTap: () => onToggle(style),
              ),
          ],
        ),
        if (note != null) _StyleNote(text: note),
      ],
    );
  }
}

class _TempoPicker extends ConsumerWidget {
  const _TempoPicker({required this.bounds, required this.selected, required this.notifier});

  final BpmRange bounds;
  final BpmRange? selected;
  final SongFilterNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final range = selected ?? bounds;
    final presets = tempoPresets(bounds, ref.watch(tuningProvider).songTags);
    final hasRange = bounds.high > bounds.low;
    final endStyle = Theme.of(
      context,
    ).textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _FilterSizes.side),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: _FilterSizes.tempoTopMinHeight),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      tempoRangeText(l10n, range, bounds),
                      style: Theme.of(
                        context,
                      ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              if (selected != null)
                TextButton(
                  onPressed: () => notifier.setBpm(null),
                  child: Text(l10n.libraryTempoAny),
                ),
            ],
          ),
          if (hasRange)
            GlassRangeSlider(
              surface: context.colors.surfaceContainer,
              min: bounds.low.toDouble(),
              max: bounds.high.toDouble(),
              divisions: bounds.high - bounds.low,
              values: RangeValues(range.low.toDouble(), range.high.toDouble()),
              semanticFormatterCallback: (value) => l10n.libraryTempoBpm(value.round()),
              onChanged: (values) {
                final picked = BpmRange(values.start.round(), values.end.round());
                notifier.setBpm(picked == bounds ? null : picked);
              },
            ),
          if (hasRange)
            // The slider's ends: "70" and "185 BPM".
            Padding(
              padding: const EdgeInsets.only(bottom: _FilterSizes.searchBottom),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${bounds.low}', style: endStyle),
                  Text(l10n.libraryTempoBpm(bounds.high), style: endStyle),
                ],
              ),
            ),
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              for (final preset in presets)
                _SteadyChip(
                  label: preset.name(l10n),
                  smallText: preset.rangeText(l10n),
                  isSelected: selected == preset.range,
                  onSelected: () => notifier.togglePreset(preset.range),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.selection, required this.matchCount, required this.songCount});

  final FilterSelection selection;
  final int matchCount;
  final int songCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(songFilterProvider.notifier);
    final hasPicks = !selection.isEmpty;
    final showLabel = !hasPicks
        ? l10n.libraryFilterShowAll(songCount)
        : matchCount > 0
        ? l10n.libraryFilterShow(matchCount)
        : l10n.libraryFilterNoMatch;
    return Material(
      color: context.colors.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          // The design's sheet buttons: 16 dp above and at the sides, 4 + 12 dp below.
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              PillButton(
                label: l10n.libraryFilterClearAll,
                style: PillButtonStyle.tonal,
                onPressed: hasPicks ? notifier.clear : null,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: PillButton(
                  label: showLabel,
                  onPressed: hasPicks && matchCount == 0 ? null : () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, AppSpacing.sm),
    child: Semantics(
      header: true,
      child: Text(text, style: context.appText.groupLabel.copyWith(color: context.colors.primary)),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.sm, AppSpacing.xl, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Text(text, style: context.appText.note.copyWith(color: color)),
          ),
        ],
      ),
    );
  }
}

/// The note under the Style chips: "Showing the 12 biggest of 87 styles…".
class _StyleNote extends StatelessWidget {
  const _StyleNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      _FilterSizes.side,
      _FilterSizes.noteTop,
      _FilterSizes.side,
      0,
    ),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: _FilterSizes.side),
    child: Wrap(spacing: AppSpacing.sm, children: children),
  );
}

/// A filter chip with its live count; disabled at 0 unless it is on.
class _CountChip extends StatelessWidget {
  const _CountChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _SteadyChip(
    label: label,
    smallText: '$count',
    isSelected: isSelected,
    onSelected: isSelected || count > 0 ? onTap : null,
  );
}

/// A filter chip that keeps its width when picked (review R3-B03): a pick shows only as the
/// chip's fill, with no tick, so picking a chip never moves the chips after it. (A tick space
/// kept on every chip left a blank gap on the left of each unpicked chip.)
class _SteadyChip extends StatelessWidget {
  const _SteadyChip({
    required this.label,
    required this.smallText,
    required this.isSelected,
    required this.onSelected,
  });

  final String label;

  /// The count or tempo range after the name, smaller and muted: "K-pop 84", "Slow under 90".
  final String smallText;
  final bool isSelected;

  /// Null shows the chip turned off.
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final textColor = isSelected ? colors.onSecondaryContainer : colors.onSurface;
    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: _FilterSizes.countGap),
          Text(
            smallText,
            style: textTheme.bodySmall?.copyWith(
              color: isSelected ? colors.onSecondaryContainer : colors.onSurfaceVariant,
              fontFeatures: AppFonts.tabularFigures,
            ),
          ),
        ],
      ),
      labelStyle: textTheme.bodyMedium?.copyWith(color: textColor),
      padding: const EdgeInsets.symmetric(horizontal: _FilterSizes.chipPadding),
      selected: isSelected,
      showCheckmark: false,
      onSelected: onSelected == null ? null : (_) => onSelected!(),
    );
  }
}
