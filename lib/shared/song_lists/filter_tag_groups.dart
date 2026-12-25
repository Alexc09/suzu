import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/genre_name.dart';
import '../../core/l10n/language_name.dart';
import '../../data/logic/labels.dart';
import '../../data/logic/search.dart';
import '../../data/logic/song_filter.dart';
import 'filter_parts.dart';
import 'filter_tempo.dart';
import 'filter_words.dart';
import 'library_tags.dart';
import 'song_filter_scope.dart';
import 'style_chip_order.dart';

/// Style chips shown with an empty search, and at most while typing
/// (spec §4.28).
const int _biggestStylesShown = 12;
const int _maxStyleMatchesShown = 30;

/// The groups of Filter songs that use the AI's tags: Style, Language sung, Voice, Mood,
/// Instruments and Tempo. Only styles and languages that the list's songs have are offered.
class FilterTagGroups extends StatefulWidget {
  const FilterTagGroups({
    super.key,
    required this.tags,
    required this.selection,
    required this.counts,
    required this.countsWithoutPicks,
    required this.notifier,
  });

  final LibraryTags tags;
  final FilterSelection selection;
  final FilterCounts counts;
  final FilterCounts countsWithoutPicks;
  final SongFilterNotifier notifier;

  @override
  State<FilterTagGroups> createState() => _FilterTagGroupsState();
}

class _FilterTagGroupsState extends State<FilterTagGroups> {
  final _styleQuery = TextEditingController();

  /// The Style chips with an empty search, set when the groups first show (see
  /// [styleChipsAtOpen]).
  List<String>? _styleChipsAtOpen;

  /// The Language chips' order, set when the groups first show, so a chip never moves when a
  /// style or another chip is picked; only the counts change (review R2-G03).
  List<String>? _languagesAtOpen;

  @override
  void dispose() {
    _styleQuery.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final FilterTagGroups(:tags, :selection, :counts, countsWithoutPicks: most, :notifier) = widget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetGroupLabel(l10n.libraryFilterStyle),
        FilterSearchBox(
          controller: _styleQuery,
          hint: l10n.libraryFilterFindStyle,
          onChanged: (_) => setState(() {}),
        ),
        _styleChips(l10n),
        // Only instrumentals, or no song analysed yet: nothing to pick.
        if (_languagesAtOpen ??= _languagesByCount(l10n) case final languages
            when languages.isNotEmpty) ...[
          SheetGroupLabel(l10n.libraryFilterLanguage),
          FilterChipWrap(
            children: [
              for (final language in languages)
                FilterCountChip(
                  label: languageName(language, l10n),
                  count: counts.languageCounts[language] ?? 0,
                  mostCount: most.languageCounts[language] ?? 0,
                  isSelected: selection.languages.contains(language),
                  onTap: () => notifier.toggleLanguage(language),
                ),
            ],
          ),
        ],
        SheetGroupLabel(l10n.libraryFilterVoice),
        FilterChipWrap(
          children: [
            for (final voice in SongVoice.values)
              FilterCountChip(
                label: voice.label(l10n),
                count: counts.voiceCounts[voice]!,
                mostCount: most.voiceCounts[voice]!,
                isSelected: selection.voices.contains(voice),
                onTap: () => notifier.toggleVoice(voice),
              ),
          ],
        ),
        SheetGroupLabel(l10n.libraryFilterMood),
        FilterChipWrap(
          children: [
            for (final mood in SongMood.values)
              FilterCountChip(
                label: mood.label(l10n),
                count: counts.moodCounts[mood]!,
                mostCount: most.moodCounts[mood]!,
                isSelected: selection.moods.contains(mood),
                onTap: () => notifier.toggleMood(mood),
              ),
          ],
        ),
        SheetGroupLabel(l10n.libraryFilterInstruments),
        FilterChipWrap(
          children: [
            for (final tag in InstrumentTag.values)
              FilterCountChip(
                label: tag.label(l10n),
                count: counts.instrumentCounts[tag]!,
                mostCount: most.instrumentCounts[tag]!,
                isSelected: selection.instruments.contains(tag),
                onTap: () => notifier.toggleInstrument(tag),
              ),
          ],
        ),
        if (tags.bpmBounds case final bounds?) ...[
          SheetGroupLabel(l10n.libraryFilterTempo),
          FilterTempoPicker(bounds: bounds, selected: selection.bpm, notifier: notifier),
        ],
      ],
    );
  }

  Widget _styleChips(AppLocalizations l10n) {
    final FilterTagGroups(:tags, :selection, :notifier) = widget;
    final counts = widget.counts.styleCounts;
    final allStyles = [
      for (final style in tags.labels.styleCounts)
        if (shortStyleName(style.label) case final name
            when widget.counts.stylesInList.contains(name))
          name,
    ];
    final atOpen = _styleChipsAtOpen ??= styleChipsAtOpen(
      allStyles: allStyles,
      counts: counts,
      picked: selection.styles,
      biggestCount: _biggestStylesShown,
    );
    final typed = _styleQuery.text.trim();
    var shown = atOpen;
    String? note;
    if (typed.isEmpty) {
      if (allStyles.length > atOpen.length) {
        note = l10n.libraryFilterStyleNote(_biggestStylesShown, allStyles.length);
      }
    } else {
      // Picked styles stay among the matches, so picking one does not move it.
      final genreOf = {
        for (final style in tags.labels.styleCounts)
          shortStyleName(style.label): styleGroupName(style.label),
      };
      final index = SearchIndex([
        for (final style in allStyles)
          SearchItem(
            kind: SearchKind.label,
            key: style,
            text: style,
            otherNames: genreSearchNames(l10n, genreOf[style]),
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
    return FilterChipWrap(
      note: note,
      children: [
        for (final style in styleChipsShown(shown, selection.styles))
          FilterCountChip(
            label: style,
            count: counts[style] ?? 0,
            mostCount: widget.countsWithoutPicks.styleCounts[style] ?? 0,
            isSelected: selection.styles.contains(style),
            onTap: () => notifier.toggleStyle(style),
          ),
      ],
    );
  }

  /// Every language the list's songs show, most songs (with the picks at open) first.
  List<String> _languagesByCount(AppLocalizations l10n) {
    final FilterCounts(:languageCounts, :languagesInList) = widget.counts;
    return [
      for (final language in widget.tags.labels.languageCounts)
        if (languagesInList.contains(language.label)) language.label,
    ]..sort((a, b) {
      final byCount = (languageCounts[b] ?? 0).compareTo(languageCounts[a] ?? 0);
      return byCount != 0 ? byCount : languageName(a, l10n).compareTo(languageName(b, l10n));
    });
  }
}
