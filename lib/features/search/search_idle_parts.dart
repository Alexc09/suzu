import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/language_name.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../data/database/enums.dart';
import '../../data/logic/labels.dart';
import 'search_results_top.dart';
import 'search_view_model.dart';
import 'search_widgets.dart';

/// What Search shows before typing (spec §4.9; design tonal-search.js `browse`): recent
/// searches and Browse by (AI).

/// Sizes from design tonal-search.css (`.ss-rec-main`, `.ss-quiet`, `.ss-browse`).
const double _recentRowMinHeight = 52;
const double _recentIconSize = 22;
const double _smallIconSize = 20;
const double _quietTop = 6;
const double _noteIconSize = 18;
const double _noteIconGap = 10;

class RecentSearchesSection extends StatelessWidget {
  const RecentSearchesSection({
    super.key,
    required this.recent,
    required this.onPick,
    required this.onRemove,
    required this.onClearAll,
  });

  final List<String> recent;
  final ValueChanged<String> onPick;
  final ValueChanged<String> onRemove;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final muted = colors.onSurfaceVariant;
    return Padding(
      // `.ss-browse` padding-bottom.
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SearchSectionHeader(
            title: l10n.searchRecent,
            action: recent.isEmpty
                ? null
                : SearchHeaderButton(label: l10n.searchClear, onPressed: onClearAll),
          ),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.textSide,
                _quietTop,
                AppSpacing.textSide,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Icon(AppIcons.history, size: _smallIconSize, color: muted),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      l10n.searchRecentEmpty,
                      style: context.appText.note.copyWith(color: muted),
                    ),
                  ),
                ],
              ),
            )
          else
            for (final query in recent)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        button: true,
                        child: InkWell(
                          onTap: () => onPick(query),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: _recentRowMinHeight),
                            child: Padding(
                              padding: const EdgeInsetsDirectional.only(
                                start: AppSpacing.textSide,
                                end: AppSpacing.md,
                              ),
                              child: Row(
                                children: [
                                  Icon(AppIcons.history, size: _recentIconSize, color: muted),
                                  const SizedBox(width: AppSpacing.lg),
                                  Expanded(
                                    child: Text(
                                      query,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.appText.rowTitle.copyWith(
                                        fontWeight: FontWeight.w400,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.searchRemoveRecent(query),
                      onPressed: () => onRemove(query),
                      icon: Icon(AppIcons.close, size: _smallIconSize, color: muted),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class BrowseBySection extends StatelessWidget {
  const BrowseBySection({
    super.key,
    required this.browseBy,
    required this.onAdd,
    required this.onHideLanguage,
  });

  final BrowseBy browseBy;

  /// A tap adds the label to the search as a block (design tonal-search.js:295).
  final void Function(LabelKind kind, String label) onAdd;

  /// Press and hold a language to hide it (design tonal-styles.js "hold-to-hide").
  final void Function(LabelCount language) onHideLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    Widget note(IconData icon, String text, double top) => Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.textSide, top, AppSpacing.textSide, 0),
      child: Semantics(
        container: true,
        child: Row(
          children: [
            Icon(icon, size: _noteIconSize, color: colors.onSurfaceVariant),
            const SizedBox(width: _noteIconGap),
            Expanded(
              child: Text(
                text,
                style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SearchSectionHeader(title: l10n.searchBrowseBy),
          if (browseBy.styles.isNotEmpty) ...[
            _ChipGroupLabel(l10n.searchBrowseStyles),
            _CountChips(labels: browseBy.styles, onTap: onAdd),
          ],
          if (browseBy.languages.isNotEmpty) ...[
            _ChipGroupLabel(l10n.searchBrowseLanguages),
            _CountChips(labels: browseBy.languages, onTap: onAdd, onLongPress: onHideLanguage),
          ],
          // Only while analysis runs (design `T.tags.phase() === 'progress'`).
          if (browseBy.isAnalysisActive && browseBy.isAnalysing)
            note(AppIcons.hourglassTop, l10n.searchBrowseNoteAnalysing, AppSpacing.md),
          if (browseBy.languages.isNotEmpty)
            note(AppIcons.touchApp, l10n.searchBrowseHoldHint, AppSpacing.sm),
        ],
      ),
    );
  }
}

/// "Styles" / "Languages sung" (design `.ss-sub`): 600 13/13, muted, 10 above and 8 below.
class _ChipGroupLabel extends StatelessWidget {
  const _ChipGroupLabel(this.text);
  final String text;

  static const double _top = 10;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      _top,
      AppSpacing.textSide,
      AppSpacing.sm - SearchCountChip.touchOverhang,
    ),
    child: Semantics(
      container: true,
      header: true,
      child: Text(
        text,
        style: context.appText.note.copyWith(
          color: context.colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          height: 1,
        ),
      ),
    ),
  );
}

/// Count chips (design `.ss-chips`): 20 at the start, 16 at the end, 4 below, 8 apart.
class _CountChips extends StatelessWidget {
  const _CountChips({required this.labels, required this.onTap, this.onLongPress});

  final List<LabelCount> labels;
  final void Function(LabelKind kind, String label) onTap;
  final void Function(LabelCount label)? onLongPress;

  static String _nameOf(AppLocalizations l10n, LabelCount label) => label.kind == LabelKind.language
      ? languageName(label.label, l10n)
      : labelDisplayName(label.kind, label.label);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final longPress = onLongPress;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.textSide,
        0,
        AppSpacing.lg,
        AppSpacing.xs - SearchCountChip.touchOverhang,
      ),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm - 2 * SearchCountChip.touchOverhang,
        children: [
          for (final label in labels)
            SearchCountChip(
              label: _nameOf(l10n, label),
              count: label.songCount,
              semanticsLabel: l10n.searchChipLabel(_nameOf(l10n, label), label.songCount),
              onTap: () => onTap(label.kind, label.label),
              onLongPress: longPress == null ? null : () => longPress(label),
            ),
        ],
      ),
    );
  }
}
