import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import 'search_block_words.dart';
import 'search_blocks.dart';
import 'search_view_model.dart';

/// "Add to search" (design tonal-search-query.js `openPicker`): every label the songs have, by
/// kind, with counts; a tap adds a label, a tap on a picked one takes it out. Its own field finds
/// a label; Styles shows the 16 biggest until something is typed.
Future<void> showSearchPickerSheet(
  BuildContext context,
  NotifierProvider<SearchViewModel, SearchState> provider,
) => showAppBottomSheet<void>(
  context: context,
  builder: (_) => _SearchPickerSheet(provider: provider),
);

class _SearchPickerSheet extends ConsumerStatefulWidget {
  const _SearchPickerSheet({required this.provider});

  final NotifierProvider<SearchViewModel, SearchState> provider;

  @override
  ConsumerState<_SearchPickerSheet> createState() => _SearchPickerSheetState();
}

class _SearchPickerSheetState extends ConsumerState<_SearchPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = ref.watch(widget.provider);
    final viewModel = ref.read(widget.provider.notifier);
    final offers = state.labelSets?.offers ?? const <SearchLabelOffer>[];
    final picked = {for (final b in state.blocks) b.key};
    final sections = <Widget>[];
    for (final kind in SearchBlockKind.values) {
      final list = searchPickerList(
        offers: offers,
        kind: kind,
        picked: picked,
        query: _query,
        nameOf: l10n.searchBlockName,
      );
      if (list.shown.isEmpty) continue;
      sections.add(_SectionTitle(l10n.searchPickerSection(kind.name)));
      sections.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.textSide, 0, AppSpacing.textSide, 6),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final offer in list.shown)
                FilterChip(
                  label: Text('${l10n.searchBlockName(offer.key)}  ${offer.songCount}'),
                  selected: picked.contains(offer.key),
                  onSelected: (_) => viewModel.toggleBlock(offer.key),
                ),
              if (list.hasMore)
                SizedBox(
                  width: double.infinity,
                  child: Text(
                    _query.trim().isEmpty
                        ? l10n.searchPickerStylesCapped(searchPickerStyleCap, list.total)
                        : l10n.searchPickerKeepTyping,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
      );
    }
    return BottomSheetFrame(
      title: l10n.searchPickerTitle,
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
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xs),
            child: Semantics(
              label: l10n.searchPickerFieldLabel,
              child: TextField(
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchPickerField,
                  filled: true,
                  fillColor: colors.surfaceContainerHigh,
                  prefixIcon: const Icon(AppIcons.search),
                  border: const OutlineInputBorder(
                    borderRadius: AppRadii.pillRadius,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          if (sections.isEmpty) _NoLabel(query: _query.trim()) else ...sections,
        ],
      ),
    );
  }
}

/// A kind heading in the sheet (design `.srt-oh`): 650 13, `primary`.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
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

/// "No label starts with “x”" (design `search-picker-empty`).
class _NoLabel extends StatelessWidget {
  const _NoLabel({required this.query});
  final String query;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xl),
      child: Column(
        children: [
          Icon(AppIcons.searchOff, color: colors.primary),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.searchPickerNone(query),
            textAlign: TextAlign.center,
            style: context.appText.rowTitle.copyWith(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.searchPickerNoneHint,
            textAlign: TextAlign.center,
            style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
