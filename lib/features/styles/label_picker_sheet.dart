import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/l10n/genre_name.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/empty_state.dart';
import 'package:music_player/core/widgets/list_skeleton.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/widgets/save_or_tell.dart';
import 'package:music_player/core/widgets/search_text_field.dart';
import 'package:music_player/core/widgets/sheet_message.dart';
import 'package:music_player/data/analysis/analysis_running.dart';
import 'package:music_player/data/database/enums.dart' show LabelKind;
import 'package:music_player/data/logic/search.dart';
import 'package:music_player/shared/song_lists/style_search_names.dart';

import 'label_row.dart';
import 'styles_providers.dart';
import 'styles_state.dart';

/// Labels listed under "Most songs" when nothing is typed (spec §4.28).
const int _mostSongsShown = 8;

/// A message about a pin that can't be saved shows over the sheet, and moves to the page when it closes.
Future<void> showLabelPickerSheet(BuildContext context) async {
  final page = ScaffoldMessenger.of(context);
  final message = SheetMessage();
  await showAppBottomSheet<void>(
    context: context,
    builder: (_) => SheetMessageScope(message: message, child: const LabelPickerSheet()),
  );
  message.moveToPage(page);
}

/// The labels the picker lists for [query]: one search over styles and
/// languages with the app's one search rule (spec §0, §6.7): word-start
/// matches first, then matches inside a word, then the styles of a genre with
/// that name; most songs first in each.
List<LabelWithCount> searchLabels(StylesState state, String query, AppLocalizations l10n) {
  final index = SearchIndex([
    for (final MapEntry(key: key, value: count) in state.countByLabel.entries)
      SearchItem(
        kind: SearchKind.label,
        key: '${key.kind.name}:${key.label}',
        text: labelName(l10n, key),
        otherNames: key.kind == LabelKind.style ? styleSearchNames(l10n, key.label) : const [],
        count: count,
      ),
  ]);
  final byId = {for (final key in state.countByLabel.keys) '${key.kind.name}:${key.label}': key};
  return [
    for (final hit in index.search(query)) LabelWithCount(byId[hit.item.key]!, hit.item.count),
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
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: SearchTextField(
                    controller: _query,
                    label: l10n.stylesPickerFieldLabel,
                    hint: l10n.stylesPickerSearch,
                    onChanged: (_) => setState(() {}),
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
      return [_GroupLabel(l10n.stylesPickerLabelCount(matches.length)), _rows(matches, state)];
    }
    final pinned = [for (final key in state.pinned) LabelWithCount(key, state.countOf(key))];
    final mostSongs = sortByCount([
      for (final entry in state.countByLabel.entries)
        if (!state.isPinned(entry.key) && !state.isHidden(entry.key))
          LabelWithCount(entry.key, entry.value),
    ], nameOf: (key) => labelName(l10n, key)).take(_mostSongsShown);
    return [
      if (pinned.isNotEmpty) ...[_GroupLabel(l10n.stylesPinned), _rows(pinned, state)],
      _GroupLabel(l10n.stylesPickerMostSongs),
      _rows(mostSongs, state),
    ];
  }

  Widget _rows(Iterable<LabelWithCount> labels, StylesState state) => OptionList(
    bottom: AppSpacing.sm,
    children: [for (final label in labels) _PickerRow(label: label, state: state)],
  );
}

/// Design `.sty-opt`, as high as its two lines make it.
const double _rowMinHeight = 57;

/// The pin is a mark that several rows can have, so it gets no tile and no picked look.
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
      if (key.styleGroup case final group?) genreName(l10n, group),
      if (isPinned) l10n.stylesPinned,
      if (state.isHidden(key)) l10n.stylesHiddenByYou,
    ];
    return Semantics(
      enabled: true,
      toggled: isPinned,
      child: OptionRow(
        mark: Icon(
          AppIcons.pushPin,
          fill: isPinned ? 1 : 0,
          color: isPinned ? colors.primary : colors.onSurfaceVariant,
        ),
        title: labelName(l10n, key),
        isTitleStrong: isPinned,
        isChoice: true,
        minHeight: _rowMinHeight,
        subtitleSpan: TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: _KindBadge(labelKindText(l10n, key.kind)),
            ),
            if (details.isNotEmpty) TextSpan(text: details.reduce(l10n.libraryJoined)),
          ],
        ),
        trailing: Text(
          labelSongCountText(
            l10n,
            label.songCount,
            isAnalysing: ref.watch(isAnalysisRunningProvider),
          ),
          style: context.appText.rowTrailing.copyWith(color: colors.onSurfaceVariant),
        ),
        onTap: () {
          final actions = ref.read(stylesActionsProvider);
          saveOrTell(context, () async {
            await actions.togglePin(key);
            return true;
          });
        },
      ),
    );
  }
}

/// "Style", "Language", "Mood" or "Instrument" in a thin frame (design `.sty-type`).
class _KindBadge extends StatelessWidget {
  const _KindBadge(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsetsDirectional.only(end: 6),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        border: Border.all(color: colors.outline),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Text(
        text,
        style: context.appText.tag.copyWith(
          fontWeight: FontWeight.w400,
          color: colors.onSurfaceVariant,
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
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      AppSpacing.md,
      AppSpacing.textSide,
      AppSpacing.sm,
    ),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: context.appText.groupLabel.copyWith(color: context.colors.primary, height: 1),
      ),
    ),
  );
}
