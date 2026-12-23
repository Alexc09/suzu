import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/song_selection.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/app_top_bar.dart';
import '../../core/widgets/double_tap_guard.dart';

/// Selection mode's contextual top bar (design tonal-select.css `.sel-bar`): ✕, "3 selected"
/// ("Select songs" while none is ticked) and Select all / Deselect all, in place of the page's own top bar's buttons. It has no fill, only
/// a veil that fades out [AppTopBar.veilOverhang] below it; that part is in its size, so it slides
/// away with it.
class SelectionTopBar extends ConsumerStatefulWidget {
  const SelectionTopBar({super.key});

  @override
  ConsumerState<SelectionTopBar> createState() => _SelectionTopBarState();
}

class _SelectionTopBarState extends ConsumerState<SelectionTopBar> {
  // Design `.sel-count`: Figtree 650, 20 / 28.
  static const double _countLineHeight = 28;
  static const double _endPadding = 8;
  static const double _selectAllPadding = 14;

  /// What the bar showed last while selecting, so it keeps its text while sliding out.
  ({int count, int listCount, bool isAllSelected})? _shown;

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(
      songSelectionProvider.select(
        (state) => state.isActive
            ? (
                count: state.selectedIds.length,
                listCount: state.listSongIds.length,
                isAllSelected: state.isAllSelected,
              )
            : null,
      ),
    );
    final shown = _shown = current ?? _shown;
    if (shown == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    return Semantics(
      container: true,
      label: l10n.selectionTopBarLabel,
      explicitChildNodes: true,
      child: GlassVeilPane(
        kind: GlassKind.pageVeil,
        isShown: true,
        child: Padding(
          padding: const EdgeInsets.only(bottom: AppTopBar.veilOverhang),
          child: _bar(context, shown),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, ({int count, int listCount, bool isAllSelected}) shown) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final selection = ref.read(songSelectionProvider.notifier);
    final countStyle = context.appText.topBarTitle.copyWith(
      height: _countLineHeight / context.appText.topBarTitle.fontSize!,
      fontFeatures: AppFonts.tabularFigures,
      color: colors.onSurface,
    );
    // A tap beside the buttons must not tick the row under the bar.
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () {},
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          top: MediaQuery.paddingOf(context).top,
          start: AppSizes.topBarSidePadding,
          end: _endPadding,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.topBarHeight),
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  // The page's Back button comes back in its place.
                  DoubleTapGuard.ignoreSecondTap(context);
                  selection.exit();
                },
                tooltip: l10n.selectionClose,
                icon: Icon(AppIcons.close, color: colors.onSurface),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    shown.count == 0 ? l10n.selectionNone : l10n.selectionCount(shown.count),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: countStyle,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              TextButton(
                onPressed: shown.isAllSelected ? selection.deselectAll : selection.selectAll,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, AppSizes.pillButtonHeight),
                  padding: const EdgeInsets.symmetric(horizontal: _selectAllPadding),
                  shape: const StadiumBorder(),
                  foregroundColor: colors.primary,
                ),
                child: Semantics(
                  label: shown.isAllSelected
                      ? l10n.selectionDeselectAllLabel
                      : l10n.selectionSelectAllLabel(shown.listCount),
                  child: ExcludeSemantics(
                    child: Text(
                      shown.isAllSelected ? l10n.selectionDeselectAll : l10n.selectionSelectAll,
                      maxLines: 1,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
