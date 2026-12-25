import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/delete/in_list_undo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/language_name.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/soft_buttons.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/chords/library_progressions_repository.dart';
import '../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../data/logic/labels.dart' show shownStyleName;
import '../../data/logic/song_filter.dart';
import 'filter_sheet.dart';
import 'filter_words.dart';
import 'library_tags.dart';
import 'progression_words.dart';
import 'song_filter_scope.dart';

/// The Filter button above the list of [scope].
class SongFilterButton extends ConsumerWidget {
  const SongFilterButton({super.key, required this.scope, this.beforeOpening});

  final SongFilterScope scope;
  final VoidCallback? beforeOpening;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SoftFilterButton(
    count: activeFilterOf(ref.watch, scope.filter).pickCount,
    onPressed: () {
      beforeOpening?.call();
      showFilterSheet(context, scope);
    },
  );
}

/// Clears the list's filters, with Undo.
void _clearFilters(BuildContext context, SongFilterNotifier notifier) {
  DoubleTapGuard.ignoreSecondTap(context);
  final before = notifier.clear();
  showAppSnackBar(
    context,
    message: AppLocalizations.of(context).libraryFiltersCleared,
    onUndo: () => notifier.restore(before),
  );
}

/// The filters that are on, each removable, and "Clear all" with Undo.
class ActiveFilterChips extends ConsumerWidget {
  const ActiveFilterChips({super.key, required this.scope});

  final SongFilterScope scope;

  /// The design's 10 dp less the chips' 8 dp tap margin.
  static const double _bottom = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final selection = activeFilterOf(ref.watch, scope.filter);
    final notifier = ref.read(scope.filter.notifier);
    final bounds = selection.bpm == null
        ? null
        : ref.watch(libraryTagsProvider.select((tags) => tags.value?.bpmBounds));
    final thisYear = ref.watch(clockProvider).now().year;
    final chips = <(String, VoidCallback)>[
      if (selection.hasName)
        (l10n.libraryFilterNameChip(selection.name.trim()), () => notifier.setName('')),
      for (final year in selection.addedYears)
        (year.chipLabel(l10n, thisYear: thisYear), () => notifier.toggleAddedYear(year)),
      if (selection.minStars case final stars?) (starsOrMoreText(l10n, stars), notifier.clearStars),
      for (final s in selection.styles) (shownStyleName(s), () => notifier.toggleStyle(s)),
      for (final l in selection.languages)
        (languageName(l, l10n), () => notifier.toggleLanguage(l)),
      for (final v in selection.voices) (v.label(l10n), () => notifier.toggleVoice(v)),
      for (final m in selection.moods) (m.label(l10n), () => notifier.toggleMood(m)),
      for (final t in selection.instruments) (t.label(l10n), () => notifier.toggleInstrument(t)),
      if (selection.bpm case final range?)
        (tempoRangeText(l10n, range, bounds ?? const BpmRange(0, 0)), () => notifier.setBpm(null)),
    ];
    final progressions = ref.watch(allProgressionsProvider);
    // The chips wrap onto more lines instead of scrolling sideways, so every filter and "Clear
    // all" show with the page's side margin (review R2-G05).
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.listSide, 0, AppSpacing.listSide, _bottom),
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
          for (final id in selection.progressions)
            ActiveFilterChip(
              label: progressionLine(l10n, id, progressions),
              removeLabel: l10n.libraryFilterRemove(spokenProgressionLine(l10n, id, progressions)),
              onRemove: () => notifier.toggleProgression(id),
            ),
          ClearFiltersButton(
            label: l10n.libraryFilterClearAll,
            onPressed: () => _clearFilters(context, notifier),
          ),
        ],
      ),
    );
  }
}

/// In place of the songs of the list [listKey] when none passes the filters. The Undo strip of a
/// song deleted from it just before stays above.
class NoSongsMatchFilters extends ConsumerWidget {
  const NoSongsMatchFilters({super.key, required this.scope, required this.listKey});

  final SongFilterScope scope;
  final Object listKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final undo = ref.watch(inListUndoProvider);
    final picked = ref.watch(scope.filter.select((filter) => filter.progressions));
    final progressions = picked.isEmpty ? null : ref.watch(libraryProgressionsProvider).value;
    final progressionMessage = progressions == null
        ? null
        : picked.every(progressions.isDeleted)
        ? l10n.progressionDeletedFilter
        : progressionsWaitMessage(
            l10n,
            progressions.waitingSongIds.length,
            hasFailed: ref.watch(hasProgressionsFailedProvider),
          );
    final message = EmptyState(
      icon: AppIcons.filterListOff,
      title: l10n.libraryFilterEmptyTitle,
      message: progressionMessage ?? l10n.libraryFilterEmptyText,
      actions: [
        PillButton(
          label: l10n.libraryFilterClearFilters,
          style: PillButtonStyle.tonal,
          onPressed: () => _clearFilters(context, ref.read(scope.filter.notifier)),
        ),
      ],
    );
    if (undo == null || inListUndoIndex(undo, listKey, const []) == null) return message;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        InListUndoStrip(undo: undo),
        message,
      ],
    );
  }
}

/// Sizes of the active-filter chips (design tonal-sort.css `.flt-chip`, `.flt-clear`). Each keeps a 48 dp tap area
/// around its smaller visible shape, as the design's `::after` does.
abstract final class ActiveFilterSizes {
  static const double chipHeight = AppSizes.chipHeight;
  static const double chipIcon = 16;
  static const double chipGap = AppSpacing.xs;
  static const EdgeInsetsDirectional chipPadding = EdgeInsetsDirectional.only(start: 12, end: 8);
  static const double clearAllSidePadding = 10;
}

/// One filter that is on, under the Sort row: its name and ✕. Tapping anywhere removes it.
class ActiveFilterChip extends StatelessWidget {
  const ActiveFilterChip({
    super.key,
    required this.label,
    required this.removeLabel,
    required this.onRemove,
  });

  final String label;

  /// What a screen reader says: "Remove filter K-pop".
  final String removeLabel;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: removeLabel,
      excludeSemantics: true,
      child: SizedBox(
        height: AppSizes.minTouchTarget,
        child: InkWell(
          onTap: () {
            DoubleTapGuard.ignoreSecondTap(context);
            onRemove();
          },
          borderRadius: AppRadii.chipRadius,
          child: Center(
            widthFactor: 1,
            child: Material(
              color: colors.secondaryContainer,
              borderRadius: AppRadii.chipRadius,
              child: Container(
                height: ActiveFilterSizes.chipHeight,
                padding: ActiveFilterSizes.chipPadding,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // A typed name can be longer than the screen.
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.appText.tagChip.copyWith(color: colors.onSecondaryContainer),
                      ),
                    ),
                    const SizedBox(width: ActiveFilterSizes.chipGap),
                    Icon(
                      AppIcons.close,
                      size: ActiveFilterSizes.chipIcon,
                      color: colors.onSecondaryContainer,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Clear all" after the active filters: small primary text, 32 dp visible, 48 dp to tap.
class ClearFiltersButton extends StatelessWidget {
  const ClearFiltersButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: SizedBox(
        height: AppSizes.minTouchTarget,
        child: InkWell(
          onTap: onPressed,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: ActiveFilterSizes.clearAllSidePadding),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: context.appText.tagChip.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
