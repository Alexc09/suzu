import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/min_touch_target.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/search_text_field.dart';
import 'search_block_words.dart';
import 'search_blocks.dart';
import 'search_view_model.dart';

/// The list one filter button opens (design tonal-search-query.js `openPicker`): the labels of
/// [kind] the songs have, with counts. A tap adds a label, a tap on a picked one takes it out.
/// Styles and instruments have a field to find one; styles show the 16 biggest until something is
/// typed.
Future<void> showSearchPickerSheet(
  BuildContext context,
  NotifierProvider<SearchViewModel, SearchState> provider,
  SearchBlockKind kind,
) => showAppBottomSheet<void>(
  context: context,
  builder: (_) => _SearchPickerSheet(provider: provider, kind: kind),
);

class _SearchPickerSheet extends ConsumerStatefulWidget {
  const _SearchPickerSheet({required this.provider, required this.kind});

  final NotifierProvider<SearchViewModel, SearchState> provider;
  final SearchBlockKind kind;

  @override
  ConsumerState<_SearchPickerSheet> createState() => _SearchPickerSheetState();
}

class _SearchPickerSheetState extends ConsumerState<_SearchPickerSheet> {
  final TextEditingController _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(widget.provider);
    final viewModel = ref.read(widget.provider.notifier);
    final picked = {for (final b in state.blocks) b.key};
    final query = _text.text.trim();
    final offers = state.labelSets?.offers;
    // Loaded, and no song has a label of any kind ("With vocals" is offered also for 0 songs).
    final hasNoLabels = offers?.every((offer) => offer.songCount == 0) ?? false;
    final noneHint = hasNoLabels ? l10n.searchPickerNotAnalysed : l10n.searchPickerNoneHint;
    final list = searchPickerList(
      offers: offers ?? const [],
      kind: widget.kind,
      picked: picked,
      query: query,
      nameOf: l10n.searchBlockName,
      otherNamesOf: l10n.searchBlockOtherNames,
    );
    final fieldHint = switch (widget.kind) {
      SearchBlockKind.style => l10n.searchPickerFindStyle,
      SearchBlockKind.instrument => l10n.searchPickerFindInstrument,
      _ => null,
    };
    return BottomSheetFrame(
      title: l10n.searchFilterName(widget.kind.name),
      subtitle: l10n.searchPickerHint,
      footer: PillButton(
        label: state.hasBlocks
            ? l10n.searchPickerShowSongs(state.songCount)
            : l10n.searchPickerDone,
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (fieldHint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: SearchTextField(
                controller: _text,
                label: l10n.searchPickerFieldLabel,
                hint: fieldHint,
                onChanged: (_) => setState(() {}),
              ),
            ),
          if (offers == null && state.loadError == null)
            const ListSkeleton(rowCount: 4)
          else if (list.shown.isEmpty)
            EmptyState(
              icon: AppIcons.searchOff,
              title: query.isEmpty ? noneHint : l10n.searchPickerNone(query),
              message: query.isEmpty ? null : noneHint,
            )
          else
            MinTouchTargetArea(
              child: Padding(
                padding: _chipsPadding,
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final offer in list.shown)
                      _LabelChip(
                        name: l10n.searchBlockName(offer.key),
                        songCount: offer.songCount,
                        isPicked: picked.contains(offer.key),
                        onTap: () => viewModel.toggleBlock(offer.key),
                      ),
                    if (list.hasMore)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: _noteTop),
                        child: Text(
                          query.isEmpty
                              ? l10n.searchPickerStylesCapped(searchPickerStyleCap, list.total)
                              : l10n.searchPickerKeepTyping,
                          style: Theme.of(
                            context,
                          ).textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Design `.flt-chips` and the 2 above `.flt-note`.
const EdgeInsets _chipsPadding = EdgeInsets.fromLTRB(
  AppSpacing.textSide,
  0,
  AppSpacing.textSide,
  6,
);
const double _noteTop = 2;

/// "J-pop 121" (design `.chip.flt-opt`): a pick shows only as the fill, so the chips after it
/// never move.
class _LabelChip extends StatelessWidget {
  const _LabelChip({
    required this.name,
    required this.songCount,
    required this.isPicked,
    required this.onTap,
  });

  final String name;
  final int songCount;
  final bool isPicked;
  final VoidCallback onTap;

  /// Takes off the 2 that the frame adds, so the chip is 32 high.
  static const VisualDensity _density = VisualDensity(vertical: -1);

  /// Beside the chip's own 8 around its label.
  static const double _sidePadding = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    // Not picked: the sheet shows through (design `.chip`). A chip's own Material paints the
    // canvas colour under any see-through fill.
    return MinTouchTarget(
      child: Theme(
        data: Theme.of(context).copyWith(canvasColor: Colors.transparent),
        child: FilterChip(
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: _density,
          color: WidgetStatePropertyAll(isPicked ? colors.secondaryContainer : Colors.transparent),
          label: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.sm,
            children: [
              Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
              Text(
                '$songCount',
                style: textTheme.bodySmall?.copyWith(
                  color: isPicked ? colors.onSecondaryContainer : colors.onSurfaceVariant,
                  fontFeatures: AppFonts.tabularFigures,
                ),
              ),
            ],
          ),
          labelStyle: textTheme.bodyMedium?.copyWith(
            color: isPicked ? colors.onSecondaryContainer : colors.onSurface,
          ),
          padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
          selected: isPicked,
          showCheckmark: false,
          onSelected: (_) => onTap(),
        ),
      ),
    );
  }
}
