import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/save_or_tell.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/enums.dart';

import '../../core/widgets/double_tap_guard.dart';
import '../../core/widgets/list_scrollbar.dart';
import '../../core/widgets/long_sliver_list.dart';
import '../../core/widgets/whole_words.dart';
import '../../shared/analysis_start.dart';
import 'label_page.dart';
import 'label_picker_sheet.dart';
import 'label_row.dart';
import 'more_styles_section.dart';
import 'styles_analysis_card.dart';
import 'styles_chips.dart';
import 'styles_providers.dart';
import 'styles_state.dart';
import 'title_with_count.dart';

/// Styles tab spacing from the design (tonal-app.css `.tab-panel`, `.list-head`, `.sec-title`;
/// tonal-styles.css `.sty-head`, `.sty-sec`, `.sty-hid`, `.sty-empty`).
abstract final class _TabSizes {
  /// The tab panel's 8 dp above everything.
  static const double panelTop = AppSpacing.sm;
  static const EdgeInsets pinnedHeaderPadding = EdgeInsets.fromLTRB(20, 8, 16, 8);
  static const EdgeInsets sectionTitlePadding = EdgeInsets.fromLTRB(20, 20, 20, 12);
  static const EdgeInsets chipsTitlePadding = EdgeInsets.fromLTRB(
    20,
    20,
    20,
    12 - StylesChipBlock.top,
  );
  static const double hiddenRowMinHeight = AppSizes.minTouchTarget;
  static const EdgeInsetsDirectional hiddenRowPadding = EdgeInsetsDirectional.only(
    start: 20,
    end: 12,
  );
  static const double hiddenRowGap = 12;
  static const double emptyTop = 56;
  static const EdgeInsets beforeNotePadding = EdgeInsets.symmetric(horizontal: 12, vertical: 6);
  static const double beforeNoteGap = 6;
  static const double beforeNoteIcon = 18;
}

/// Library › Styles (spec §4.4 Styles tab): the analysis card, pinned labels in the user's
/// order, more styles, languages, moods and instruments, and hidden labels. A sliver for the
/// Library page's scroll view.
class StylesTabSliver extends ConsumerStatefulWidget {
  const StylesTabSliver({super.key});

  @override
  ConsumerState<StylesTabSliver> createState() => _StylesTabSliverState();
}

class _StylesTabSliverState extends ConsumerState<StylesTabSliver> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(stylesStateProvider)) {
      AsyncValue(:final value?) =>
        value.hasAnalysisStarted ? _tab(context, l10n, value) : _beforeAnalysis(l10n, value),
      AsyncError() => SliverToBoxAdapter(
        child: EmptyState(
          icon: AppIcons.errorIcon,
          title: l10n.libraryLoadError,
          actions: [
            PillButton(
              label: l10n.libraryTryAgain,
              style: PillButtonStyle.tonal,
              onPressed: () => ref.invalidate(stylesStateProvider),
            ),
          ],
        ),
      ),
      _ => const SliverToBoxAdapter(child: ListSkeleton()),
    };
  }

  Widget _beforeAnalysis(AppLocalizations l10n, StylesState state) {
    final progress = ref.watch(analysisProgressProvider).value;
    // Results are saved several songs at a time, so the card above can count songs already.
    final hasStarted = progress != null && (progress.isActive || progress.analysedCount > 0);
    return SliverToBoxAdapter(
      child: Column(
        children: [
          const StylesAnalysisCard(),
          const SizedBox(height: _TabSizes.emptyTop),
          EmptyState(
            icon: AppIcons.graphicEq,
            title: l10n.stylesBeforeTitle,
            message: hasStarted
                ? l10n.stylesBeforeStartedText
                : l10n.stylesBeforeText(state.songCount),
            actions: [
              // "Not now" at setup, or paused in Settings. The card has its own button.
              if (progress?.activity == AnalysisActivity.notRunning)
                PillButton(
                  label: l10n.analysisStartNow,
                  style: PillButtonStyle.tonal,
                  onPressed: () => unawaited(
                    startAnalysisNow(context, ref, isPaused: progress?.isPausedByUser ?? false),
                  ),
                ),
            ],
          ),
          _BeforeNote(text: l10n.stylesBeforeCheck),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, AppLocalizations l10n, StylesState state) {
    // "84 songs so far" only while the phone really analyses (not when imported tags cover part
    // of the library).
    final isAnalysing = ref.watch(isAnalysisRunningProvider);
    String nameOf(LabelKey key) => labelName(l10n, key);
    final unpinnedStyles = state
        .visible(LabelKind.style, nameOf: nameOf)
        .where((l) => !state.isPinned(l.key))
        .toList();
    final unpinnedLanguages = state
        .visible(LabelKind.language, nameOf: nameOf)
        .where((l) => !state.isPinned(l.key))
        .toList();
    final unpinnedTags = [
      for (final kind in const [LabelKind.mood, LabelKind.instrument])
        ...state.visible(kind, nameOf: nameOf).where((l) => !state.isPinned(l.key)),
    ];
    final hidden = state.hiddenFixIdsByLabel.keys.toList()
      ..sort(
        (a, b) => labelName(l10n, a).toLowerCase().compareTo(labelName(l10n, b).toLowerCase()),
      );
    void open(LabelKey key) => openLabelPage(context, key);

    return SliverMainAxisGroup(
      slivers: [
        const SliverToBoxAdapter(child: SizedBox(height: _TabSizes.panelTop)),
        const SliverToBoxAdapter(child: StylesAnalysisCard()),
        SliverToBoxAdapter(
          child: Padding(
            padding: _TabSizes.pinnedHeaderPadding,
            // Below each other when they don't fit side by side.
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.stylesPinned,
                    style: context.appText.groupLabel.copyWith(color: context.colors.primary),
                  ),
                ),
                PillButton(
                  label: l10n.stylesPickLabels,
                  icon: AppIcons.add,
                  style: PillButtonStyle.tonal,
                  isSoft: true,
                  onPressed: () => showLabelPickerSheet(context),
                ),
              ],
            ),
          ),
        ),
        if (state.pinned.isEmpty)
          SliverToBoxAdapter(child: _Note(text: l10n.stylesNothingPinned))
        else
          _PinnedList(state: state, onOpen: open),
        MoreStylesSection(styles: unpinnedStyles, isAnalysing: isAnalysing, onOpen: open),
        if (unpinnedLanguages.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionTitle(
              title: l10n.stylesLanguagesSung,
              subtitle: l10n.stylesLanguageCount(unpinnedLanguages.length),
              padding: _TabSizes.chipsTitlePadding,
            ),
          ),
          SliverToBoxAdapter(
            child: StylesChipBlock(
              children: [
                for (final language in unpinnedLanguages)
                  LanguageHoldChip(
                    key: ValueKey(language.key),
                    label: language,
                    onTap: () => open(language.key),
                  ),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: HoldToHideNote()),
        ],
        if (unpinnedTags.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionTitle(
              title: l10n.stylesMoodsAndInstruments,
              padding: _TabSizes.chipsTitlePadding,
            ),
          ),
          SliverToBoxAdapter(
            child: StylesChipBlock(
              children: [
                for (final tag in unpinnedTags)
                  StylesTagChip(label: tag, isAnalysing: isAnalysing, onTap: () => open(tag.key)),
              ],
            ),
          ),
        ],
        if (hidden.isNotEmpty) ...[
          SliverToBoxAdapter(child: _SectionTitle(title: l10n.stylesHiddenByYou)),
          LongSliverList.builder(
            itemCount: hidden.length,
            itemBuilder: (context, index) => _HiddenRow(labelKey: hidden[index]),
          ),
        ],
      ],
    );
  }
}

/// Pinned labels with drag handles. Screen readers get "Move up" and
/// "Move down" actions instead of dragging (spec §7).
class _PinnedList extends ConsumerStatefulWidget {
  const _PinnedList({required this.state, required this.onOpen});

  final StylesState state;
  final void Function(LabelKey) onOpen;

  @override
  ConsumerState<_PinnedList> createState() => _PinnedListState();
}

class _PinnedListState extends ConsumerState<_PinnedList> {
  /// The order after a move that is not saved and read again yet.
  List<LabelKey>? _movedOrder;

  Future<void> _move(List<LabelKey> pinned, int from, int to) async {
    final order = [...pinned]
      ..removeAt(from)
      ..insert(to, pinned[from]);
    setState(() => _movedOrder = order);
    try {
      final actions = ref.read(stylesActionsProvider);
      final isSaved = await saveOrTell(context, () async {
        await actions.movePinned(from, to);
        return true;
      });
      if (isSaved != null && mounted) await ref.read(stylesStateProvider.future);
    } finally {
      // A second move meanwhile has its own order.
      if (mounted && identical(_movedOrder, order)) setState(() => _movedOrder = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final movedOrder = _movedOrder;
    // A label pinned or unpinned meanwhile: the real list.
    final pinned = movedOrder != null && setEquals(movedOrder.toSet(), state.pinned.toSet())
        ? movedOrder
        : state.pinned;
    return SliverReorderableList(
      itemCount: pinned.length,
      onReorderItem: (from, to) => unawaited(_move(pinned, from, to)),
      itemBuilder: (context, index) {
        final key = pinned[index];
        return Semantics(
          key: ValueKey(key),
          customSemanticsActions: {
            if (index > 0)
              CustomSemanticsAction(label: l10n.stylesMoveUp): () =>
                  unawaited(_move(pinned, index, index - 1)),
            if (index < pinned.length - 1)
              CustomSemanticsAction(label: l10n.stylesMoveDown): () =>
                  unawaited(_move(pinned, index, index + 1)),
          },
          child: Material(
            color: context.colors.surface,
            child: LabelRow(
              labelKey: key,
              meta: labelMetaText(
                l10n,
                key,
                state.countOf(key),
                isAnalysing: ref.watch(isAnalysisRunningProvider),
              ),
              onTap: () => widget.onOpen(key),
              dragHandle: RowDragHandle(
                child: ReorderableDragStartListener(
                  index: index,
                  child: Tooltip(
                    message: l10n.stylesDragHandle(labelName(l10n, key)),
                    child: SizedBox(
                      width: _dragHandleWidth,
                      height: AppSizes.songRowMinHeight,
                      child: Icon(AppIcons.dragIndicator, color: context.colors.onSurfaceVariant),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

const double _dragHandleWidth = 44;

class _HiddenRow extends ConsumerWidget {
  const _HiddenRow({required this.labelKey});
  final LabelKey labelKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _TabSizes.hiddenRowMinHeight),
      child: Padding(
        padding: _TabSizes.hiddenRowPadding,
        child: Row(
          children: [
            Icon(AppIcons.visibilityOff, color: colors.onSurfaceVariant),
            const SizedBox(width: _TabSizes.hiddenRowGap),
            Expanded(
              child: Text(
                labelName(l10n, labelKey),
                style: context.appText.rowTitle.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                DoubleTapGuard.ignoreSecondTap(context);
                final actions = ref.read(stylesActionsProvider);
                final isSaved = await saveOrTell(context, () async {
                  await actions.showAgain(labelKey);
                  return true;
                });
                if (isSaved == null || !context.mounted) return;
                showAppSnackBar(context, message: l10n.stylesShowsAgain(labelName(l10n, labelKey)));
              },
              child: Text(l10n.stylesShowAgain),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Languages sung  3 languages": a 20 dp title with its small count at the end.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.subtitle,
    this.padding = _TabSizes.sectionTitlePadding,
  });

  final String title;
  final String? subtitle;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final titleStyle = Theme.of(context).textTheme.titleLarge!.copyWith(color: colors.onSurface);
    final subtitle = this.subtitle;
    return Padding(
      padding: padding,
      child: subtitle == null
          ? Semantics(
              header: true,
              child: WholeWords(child: Text(title, style: titleStyle)),
            )
          : TitleWithCount(
              title: title,
              titleStyle: titleStyle,
              count: subtitle,
              countStyle: context.appText.tagChip.copyWith(color: colors.onSurfaceVariant),
              fillsWidth: true,
            ),
    );
  }
}

/// "Songs, albums, artists and folders work as normal." as a small pill before analysis.
class _BeforeNote extends StatelessWidget {
  const _BeforeNote({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide),
      child: DecoratedBox(
        decoration: ShapeDecoration(color: colors.surfaceContainer, shape: const StadiumBorder()),
        child: Padding(
          padding: _TabSizes.beforeNotePadding,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.checkCircle, size: _TabSizes.beforeNoteIcon, color: colors.primary),
              const SizedBox(width: _TabSizes.beforeNoteGap),
              Flexible(
                child: Text(
                  text,
                  style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Nothing pinned. Tap Pick labels…" (design tonal-app.css `.note`).
class _Note extends StatelessWidget {
  const _Note({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.textSide, vertical: AppSpacing.md),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}
