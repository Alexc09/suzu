import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/search.dart';

import 'label_row.dart';
import 'styles_providers.dart';
import 'styles_state.dart';

/// Labels listed under "Most songs" when nothing is typed (spec §4.28).
const int _mostSongsShown = 8;

Future<void> showLabelPickerSheet(BuildContext context) =>
    showAppBottomSheet<void>(
      context: context,
      builder: (_) => const LabelPickerSheet(),
    );

/// The labels the picker lists for [query]: one search over styles and
/// languages with the app's one search rule (spec §0, §6.7): word-start
/// matches first, then matches inside a word, then most songs.
List<LabelWithCount> searchLabels(
  StylesState state,
  String query,
  AppLocalizations l10n,
) {
  final index = SearchIndex([
    for (final MapEntry(key: key, value: count) in state.countByLabel.entries)
      SearchItem(
        kind: SearchKind.label,
        key: '${key.kind.name}:${key.label}',
        text: labelName(l10n, key),
        count: count,
      ),
  ]);
  final byId = {
    for (final key in state.countByLabel.keys)
      '${key.kind.name}:${key.label}': key,
  };
  return [
    for (final hit in index.search(query))
      LabelWithCount(byId[hit.item.key]!, hit.item.count),
  ];
}

/// "Pick labels" (spec §4.28): pin or unpin styles and languages for the
/// Styles tab. Tapping a row pins or unpins it at once.
class LabelPickerSheet extends ConsumerStatefulWidget {
  const LabelPickerSheet({super.key});

  @override
  ConsumerState<LabelPickerSheet> createState() => _LabelPickerSheetState();
}

class _LabelPickerSheetState extends ConsumerState<LabelPickerSheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(stylesStateProvider).value;
    return BottomSheetFrame(
      title: l10n.stylesPickLabels,
      subtitle: l10n.stylesPickerSubtitle,
      child: state == null
          ? const ListSkeleton(rowCount: 4)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    AppSpacing.sm,
                  ),
                  // The field needs a label for screen readers, not only a hint.
                  child: Semantics(
                    label: l10n.stylesPickerSearch,
                    textField: true,
                    child: SearchBar(
                      controller: _query,
                      hintText: l10n.stylesPickerSearch,
                      leading: const Icon(AppIcons.search),
                      elevation: const WidgetStatePropertyAll(0),
                      constraints: const BoxConstraints(
                        minHeight: AppSizes.minTouchTarget,
                      ),
                      trailing: [
                        if (_query.text.isNotEmpty)
                          IconButton(
                            tooltip: l10n.stylesClearSearch,
                            icon: const Icon(AppIcons.close),
                            onPressed: () => setState(_query.clear),
                          ),
                      ],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                ),
                ..._results(l10n, state),
              ],
            ),
    );
  }

  List<Widget> _results(AppLocalizations l10n, StylesState state) {
    final typed = _query.text.trim();
    if (typed.isNotEmpty) {
      final matches = searchLabels(state, typed, l10n);
      if (matches.isEmpty) {
        return [
          EmptyState(
            icon: AppIcons.searchOff,
            title: l10n.stylesPickerNoMatchTitle,
            message: l10n.stylesPickerNoMatchText,
          ),
        ];
      }
      return [
        _GroupLabel(l10n.stylesPickerLabelCount(matches.length)),
        for (final label in matches) _PickerRow(label: label, state: state),
      ];
    }
    final pinned = [
      for (final key in state.pinned) LabelWithCount(key, state.countOf(key)),
    ];
    final mostSongs = sortByCount([
      for (final entry in state.countByLabel.entries)
        if (!state.isPinned(entry.key)) LabelWithCount(entry.key, entry.value),
    ]).take(_mostSongsShown);
    return [
      if (pinned.isNotEmpty) ...[
        _GroupLabel(l10n.stylesPinned),
        for (final label in pinned) _PickerRow(label: label, state: state),
      ],
      _GroupLabel(l10n.stylesPickerMostSongs),
      for (final label in mostSongs) _PickerRow(label: label, state: state),
    ];
  }
}

class _PickerRow extends ConsumerWidget {
  const _PickerRow({required this.label, required this.state});

  final LabelWithCount label;
  final StylesState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final key = label.key;
    final isPinned = state.isPinned(key);
    final details = [
      labelKindText(l10n, key.kind),
      ?key.styleGroup,
      if (key.kind == LabelKind.sound) l10n.stylesSoundNotStyle,
      if (isPinned) l10n.stylesPinned,
      if (state.isHidden(key)) l10n.stylesHiddenByYou,
    ].reduce(l10n.libraryJoined);
    return Semantics(
      toggled: isPinned,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        leading: Icon(
          AppIcons.pushPin,
          fill: isPinned ? 1 : 0,
          color: isPinned ? colors.primary : colors.onSurfaceVariant,
        ),
        title: Text(labelName(l10n, key)),
        subtitle: Text(details),
        trailing: Text(
          labelSongCountText(
            l10n,
            label.songCount,
            isAnalysing: ref.watch(isAnalysisRunningProvider),
          ),
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
        ),
        onTap: () => ref.read(stylesActionsProvider).togglePin(key),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.xl,
      AppSpacing.lg,
      AppSpacing.xl,
      AppSpacing.xs,
    ),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.appText.groupLabel.copyWith(
          color: context.colors.primary,
        ),
      ),
    ),
  );
}
