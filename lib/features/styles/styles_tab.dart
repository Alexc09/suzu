import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/database/enums.dart';

import 'label_page.dart';
import 'label_picker_sheet.dart';
import 'label_row.dart';
import 'styles_providers.dart';
import 'styles_state.dart';

/// How many unpinned styles "More styles" shows before "Show all".
const int _biggestStylesShown = 6;

/// Library › Styles (spec §4.4 Styles tab): the info line, the analysis card,
/// pinned labels in the user's order, more styles, languages, hidden labels
/// and the counting rule. A sliver for the Library page's scroll view.
class StylesTabSliver extends ConsumerStatefulWidget {
  const StylesTabSliver({super.key});

  @override
  ConsumerState<StylesTabSliver> createState() => _StylesTabSliverState();
}

class _StylesTabSliverState extends ConsumerState<StylesTabSliver> {
  bool _isShowingAllStyles = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (ref.watch(stylesStateProvider)) {
      AsyncValue(:final value?) =>
        value.hasAnalysisStarted
            ? _tab(context, l10n, value)
            : _beforeAnalysis(l10n, value),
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

  Widget _beforeAnalysis(AppLocalizations l10n, StylesState state) =>
      SliverToBoxAdapter(
        child: Column(
          children: [
            EmptyState(
              icon: AppIcons.graphicEq,
              title: l10n.stylesBeforeTitle,
              message: l10n.stylesBeforeText(state.songCount),
            ),
            _Note(icon: AppIcons.checkCircle, text: l10n.stylesBeforeCheck),
          ],
        ),
      );

  Widget _tab(BuildContext context, AppLocalizations l10n, StylesState state) {
    final isAnalysing = state.isAnalysing;
    final unpinnedStyles = state
        .visible(LabelKind.style)
        .where((l) => !state.isPinned(l.key))
        .toList();
    final unpinnedLanguages = state
        .visible(LabelKind.language)
        .where((l) => !state.isPinned(l.key))
        .toList();
    final unpinnedTags = [
      for (final kind in const [LabelKind.sound, LabelKind.instrument])
        ...state.visible(kind).where((l) => !state.isPinned(l.key)),
    ];
    final hidden = state.hiddenFixIdByLabel.keys.toList()
      ..sort((a, b) => labelName(l10n, a).compareTo(labelName(l10n, b)));
    void open(LabelKey key) => openLabelPage(context, key);

    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: _Note(icon: AppIcons.info, text: l10n.stylesInfo),
        ),
        if (isAnalysing)
          SliverToBoxAdapter(child: _AnalysingCard(state: state)),
        SliverToBoxAdapter(
          child: _SectionTitle(
            title: l10n.stylesPinned,
            isSmall: true,
            trailing: PillButton(
              label: l10n.stylesPickLabels,
              icon: AppIcons.add,
              style: PillButtonStyle.tonal,
              isSmall: true,
              onPressed: () => showLabelPickerSheet(context),
            ),
          ),
        ),
        if (state.pinned.isEmpty)
          SliverToBoxAdapter(child: _Note(text: l10n.stylesNothingPinned))
        else
          _PinnedList(state: state, onOpen: open),
        SliverToBoxAdapter(
          child: _SectionTitle(
            title: l10n.stylesMoreStyles,
            subtitle: l10n.stylesStyleCount(unpinnedStyles.length),
          ),
        ),
        if (_isShowingAllStyles)
          ..._allStylesByGroup(l10n, unpinnedStyles, isAnalysing, open)
        else
          SliverList.builder(
            itemCount: unpinnedStyles.length.clamp(0, _biggestStylesShown),
            itemBuilder: (context, index) => _CompactLabelRow(
              label: unpinnedStyles[index],
              isAnalysing: isAnalysing,
              onTap: () => open(unpinnedStyles[index].key),
            ),
          ),
        if (unpinnedStyles.length > _biggestStylesShown)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.listSide,
              ),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: PillButton(
                  style: PillButtonStyle.outline,
                  isSmall: true,
                  icon: _isShowingAllStyles
                      ? AppIcons.expandLess
                      : AppIcons.expandMore,
                  label: _isShowingAllStyles
                      ? l10n.stylesShowFewer
                      : l10n.stylesShowAll(unpinnedStyles.length),
                  onPressed: () => setState(
                    () => _isShowingAllStyles = !_isShowingAllStyles,
                  ),
                ),
              ),
            ),
          ),
        if (unpinnedLanguages.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionTitle(
              title: l10n.stylesLanguagesSung,
              subtitle: l10n.stylesLanguageCount(unpinnedLanguages.length),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.listSide,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final language in unpinnedLanguages)
                    ActionChip(
                      avatar: const Icon(AppIcons.translate, size: 18),
                      label: Text(
                        l10n.libraryChipCount(
                          labelName(l10n, language.key),
                          language.songCount,
                        ),
                      ),
                      onPressed: () => open(language.key),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (unpinnedTags.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionTitle(title: l10n.stylesSoundAndInstruments),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.listSide,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  for (final tag in unpinnedTags)
                    _TagChip(
                      label: tag,
                      isAnalysing: isAnalysing,
                      onTap: () => open(tag.key),
                    ),
                ],
              ),
            ),
          ),
        ],
        if (hidden.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: _SectionTitle(title: l10n.stylesHiddenByYou),
          ),
          SliverList.builder(
            itemCount: hidden.length,
            itemBuilder: (context, index) =>
                _HiddenRow(labelKey: hidden[index]),
          ),
        ],
        SliverToBoxAdapter(
          child: _Note(icon: AppIcons.info, text: l10n.stylesRule),
        ),
      ],
    );
  }

  List<Widget> _allStylesByGroup(
    AppLocalizations l10n,
    List<LabelWithCount> styles,
    bool isAnalysing,
    void Function(LabelKey) open,
  ) {
    final byGroup = <String, List<LabelWithCount>>{};
    for (final style in styles) {
      (byGroup[style.key.styleGroup ?? ''] ??= []).add(style);
    }
    final groups = byGroup.keys.toList()..sort();
    return [
      for (final group in groups) ...[
        if (group.isNotEmpty) SliverToBoxAdapter(child: _GroupHeading(group)),
        SliverList.builder(
          itemCount: byGroup[group]!.length,
          itemBuilder: (context, index) {
            final label = byGroup[group]![index];
            return _CompactLabelRow(
              label: label,
              isAnalysing: isAnalysing,
              onTap: () => open(label.key),
            );
          },
        ),
      ],
    ];
  }
}

/// Pinned labels with drag handles. Screen readers get "Move up" and
/// "Move down" actions instead of dragging (spec §7).
class _PinnedList extends ConsumerWidget {
  const _PinnedList({required this.state, required this.onOpen});

  final StylesState state;
  final void Function(LabelKey) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(stylesActionsProvider);
    final pinned = state.pinned;
    return SliverReorderableList(
      itemCount: pinned.length,
      onReorderItem: actions.movePinned,
      itemBuilder: (context, index) {
        final key = pinned[index];
        return Semantics(
          key: ValueKey(key),
          customSemanticsActions: {
            if (index > 0)
              CustomSemanticsAction(label: l10n.stylesMoveUp): () =>
                  actions.movePinned(index, index - 1),
            if (index < pinned.length - 1)
              CustomSemanticsAction(label: l10n.stylesMoveDown): () =>
                  actions.movePinned(index, index + 1),
          },
          child: Material(
            color: context.colors.surface,
            child: LabelRow(
              labelKey: key,
              meta: labelMetaText(
                l10n,
                key,
                state.countOf(key),
                isAnalysing: state.isAnalysing,
              ),
              onTap: () => onOpen(key),
              dragHandle: ReorderableDragStartListener(
                index: index,
                child: Tooltip(
                  message: l10n.stylesDragHandle(labelName(l10n, key)),
                  child: SizedBox(
                    width: _dragHandleWidth,
                    height: AppSizes.songRowMinHeight,
                    child: Icon(
                      AppIcons.dragIndicator,
                      color: context.colors.onSurfaceVariant,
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

class _CompactLabelRow extends StatelessWidget {
  const _CompactLabelRow({
    required this.label,
    required this.isAnalysing,
    required this.onTap,
  });

  final LabelWithCount label;
  final bool isAnalysing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    // Its own Material: the page's ColoredBox would hide the ink (spec §2 pressed state).
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        minTileHeight: AppSizes.minTouchTarget,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.textSide,
        ),
        title: Text(labelName(l10n, label.key)),
        subtitle: label.key.styleGroup == null
            ? null
            : Text(label.key.styleGroup!),
        trailing: Text(
          labelSongCountText(l10n, label.songCount, isAnalysing: isAnalysing),
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        onTap: onTap,
      ),
    );
  }
}

/// A Sound or Instrument chip: icon, name and song count. Screen readers
/// also hear the kind, so Electronic the sound is told from the style.
class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.isAnalysing,
    required this.onTap,
  });

  final LabelWithCount label;
  final bool isAnalysing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final key = label.key;
    final name = labelName(l10n, key);
    return Semantics(
      button: true,
      label: l10n.stylesTagChipLabel(
        name,
        labelKindText(l10n, key.kind),
        labelSongCountText(l10n, label.songCount, isAnalysing: isAnalysing),
      ),
      excludeSemantics: true,
      child: ActionChip(
        avatar: Icon(labelIcon(key.kind), size: 18),
        label: Text(l10n.libraryChipCount(name, label.songCount)),
        onPressed: onTap,
      ),
    );
  }
}

class _HiddenRow extends ConsumerWidget {
  const _HiddenRow({required this.labelKey});
  final LabelKey labelKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        leading: Icon(
          AppIcons.visibilityOff,
          color: context.colors.onSurfaceVariant,
        ),
        title: Text(labelName(l10n, labelKey)),
        trailing: TextButton(
          onPressed: () async {
            await ref.read(stylesActionsProvider).showAgain(labelKey);
            if (context.mounted) {
              showAppSnackBar(
                context,
                message: l10n.stylesShowsAgain(labelName(l10n, labelKey)),
              );
            }
          },
          child: Text(l10n.stylesShowAgain),
        ),
      ),
    );
  }
}

class _AnalysingCard extends StatelessWidget {
  const _AnalysingCard({required this.state});
  final StylesState state;

  static const double _spinnerSize = 20;
  static const double _spinnerStroke = 2.5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.listSide,
        vertical: AppSpacing.sm,
      ),
      child: Material(
        color: colors.surfaceContainer,
        borderRadius: AppRadii.cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox.square(
                dimension: _spinnerSize,
                // A looping spinner stops under "Remove animations" (coding standards §8):
                // it then shows the share analysed so far instead.
                child: CircularProgressIndicator(
                  strokeWidth: _spinnerStroke,
                  value: AppMotion.isReduced(context)
                      ? state.analysedSongCount / state.songCount
                      : null,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.stylesAnalysingTitle(
                        state.analysedSongCount,
                        state.songCount,
                      ),
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.stylesAnalysingText,
                      style: context.appText.note.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A section heading on the Styles tab (spec §4.4): a large title with its
/// count on the right ("More styles … 90 styles"), or a small `primary`
/// label ([isSmall], "Pinned") with an optional button.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.subtitle,
    this.trailing,
    this.isSmall = false,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool isSmall;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = isSmall
        ? context.appText.groupLabel.copyWith(color: colors.primary)
        : textTheme.titleLarge?.copyWith(color: colors.onSurface);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.lg,
        AppSpacing.textSide,
        AppSpacing.xs,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: titleStyle),
            ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ?trailing,
        ],
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.group);
  final String group;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      AppSpacing.md,
      AppSpacing.textSide,
      AppSpacing.xs,
    ),
    child: Semantics(
      header: true,
      child: Text(
        group,
        style: context.appText.groupLabel.copyWith(
          color: context.colors.primary,
        ),
      ),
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
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.textSide,
        AppSpacing.sm,
        AppSpacing.textSide,
        AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18, color: color),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Text(
              text,
              style: context.appText.note.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
