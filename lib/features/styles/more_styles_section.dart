import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/tab_page_scaffold.dart';

import 'label_row.dart';
import 'styles_sort.dart';
import 'styles_sort_sheet.dart';
import 'styles_state.dart';

/// How many styles "More styles" shows before "Show all".
const int _shortListLength = 6;

/// Sizes from the design (tonal-styles.css `.sty-morehead`, `.sty-sortbtn`, `.sty-fewer`,
/// `.sty-small`, `.sty-showall`; tonal-app.css `.sgroup-t`).
abstract final class _MoreSizes {
  static const double headingTop = 20;
  static const double headingBottom = AppSpacing.sm;
  static const double barTitleTop = 12;
  static const double barTitleBottom = 10;
  static const double headingEnd = 12;
  static const double buttonsTop = 12;
  static const double titleCountGap = AppSpacing.sm;
  static const double buttonGap = 4;
  static const double buttonHeight = 36;
  static const double buttonSidePadding = 10;
  static const double buttonIcon = 18;
  static const double lineOpacity = 0.55;

  /// Below this width the bar's Sort button shows only its icon.
  static const double narrowWidth = 380;

  static const double rowMinHeight = 56;
  static const double rowVertical = 6;
  static const double rowGap = 14;
  static const EdgeInsets showAllPadding = EdgeInsets.fromLTRB(20, 8, 20, 4);
  static const EdgeInsets groupHeadingPadding = EdgeInsets.fromLTRB(20, 16, 20, 4);
}

/// Library › Styles › More styles: the heading with its Sort button, the styles in the saved
/// order (the 6 first, or all), and Show all / Show fewer. While the full list is open the
/// heading is a bar that sticks under the Library tabs, with Sort and Show fewer.
class MoreStylesSection extends ConsumerStatefulWidget {
  const MoreStylesSection({
    super.key,
    required this.styles,
    required this.isAnalysing,
    required this.onOpen,
  });

  final List<LabelWithCount> styles;
  final bool isAnalysing;
  final void Function(LabelKey key) onOpen;

  @override
  ConsumerState<MoreStylesSection> createState() => _MoreStylesSectionState();
}

class _MoreStylesSectionState extends ConsumerState<MoreStylesSection> {
  bool _isOpen = false;
  final _headingKey = GlobalKey();

  double? _headingTop() {
    final box = _headingKey.currentContext?.findRenderObject() as RenderBox?;
    return box == null || !box.attached ? null : box.localToGlobal(Offset.zero).dy;
  }

  void _toggle() {
    if (!_isOpen) {
      setState(() => _isOpen = true);
      return;
    }
    // Fold the list and bring the heading back under the tabs, where the bar was.
    final barTop = _headingTop();
    final position = Scrollable.maybeOf(context)?.position;
    setState(() => _isOpen = false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final headingTop = _headingTop();
      if (barTop == null || headingTop == null || position == null || !position.hasPixels) return;
      final target = (position.pixels + headingTop - barTop).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      position.jumpTo(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sort = ref.watch(stylesSortProvider);
    final styles = widget.styles;
    final canOpen = styles.length > _shortListLength;
    final isOpen = _isOpen && canOpen;
    final sorted = sortStyles(styles, sort, (s) => labelName(l10n, s.key));
    final shown = isOpen ? sorted : sorted.take(_shortListLength).toList();
    final showsGroups = sort == StylesSort.byFamily;
    final items = <Object>[];
    String? lastGroup;
    for (final style in shown) {
      final group = style.key.styleGroup;
      if (showsGroups && group != null && group != lastGroup) items.add(group);
      lastGroup = group;
      items.add(style);
    }
    final heading = _Heading(
      key: _headingKey,
      count: styles.length,
      isBar: isOpen,
      sort: sort,
      onShowFewer: _toggle,
    );
    return SliverMainAxisGroup(
      slivers: [
        if (isOpen) TabPagePinnedHeader(child: heading) else SliverToBoxAdapter(child: heading),
        SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, index) => switch (items[index]) {
            final String group => _GroupHeading(group),
            final LabelWithCount style => _StyleRow(
              label: style,
              isAnalysing: widget.isAnalysing,
              onTap: () => widget.onOpen(style.key),
            ),
            _ => const SizedBox.shrink(),
          },
        ),
        if (canOpen)
          SliverToBoxAdapter(
            child: Padding(
              padding: _MoreSizes.showAllPadding,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: PillButton(
                  style: PillButtonStyle.outline,
                  isSmall: true,
                  icon: isOpen ? AppIcons.expandLess : AppIcons.expandMore,
                  label: isOpen
                      ? l10n.stylesShowFewer
                      : showsGroups
                      ? l10n.stylesShowAll(styles.length)
                      : l10n.stylesShowAllPlain(styles.length),
                  onPressed: _toggle,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// "More styles 87 styles" with the Sort button; as the sticky bar, a smaller title, the bare
/// count, a line under it and Show fewer.
class _Heading extends StatelessWidget {
  const _Heading({
    super.key,
    required this.count,
    required this.isBar,
    required this.sort,
    required this.onShowFewer,
  });

  final int count;
  final bool isBar;
  final StylesSort sort;
  final VoidCallback onShowFewer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final isNarrow = MediaQuery.sizeOf(context).width < _MoreSizes.narrowWidth;
    final title = Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacing.textSide,
        isBar ? _MoreSizes.barTitleTop : _MoreSizes.headingTop,
        0,
        isBar ? _MoreSizes.barTitleBottom : _MoreSizes.headingBottom,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Semantics(
              header: true,
              child: Text(
                l10n.stylesMoreStyles,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (isBar ? textTheme.titleMedium : textTheme.titleLarge)?.copyWith(
                  color: colors.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(width: _MoreSizes.titleCountGap),
          // The short count takes only its own width; as a second Flexible it held half the
          // free space, so the bar's title was cut to "More s…" (design review A05).
          Text(
            isBar ? '$count' : l10n.stylesStyleCount(count),
            maxLines: 1,
            style: context.appText.tagChip.copyWith(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
    final buttons = Padding(
      padding: EdgeInsets.only(top: isBar ? 0 : _MoreSizes.buttonsTop),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: l10n.stylesSortButtonLabel(sort.label(l10n)),
            excludeSemantics: true,
            button: true,
            child: _BarButton(
              icon: AppIcons.swapVert,
              label: isBar && isNarrow ? null : sort.label(l10n),
              onPressed: () => showStylesSortSheet(context),
            ),
          ),
          if (isBar) ...[
            const SizedBox(width: _MoreSizes.buttonGap),
            _BarButton(
              label: l10n.stylesShowFewer,
              trailingIcon: AppIcons.expandLess,
              isTonal: true,
              onPressed: onShowFewer,
            ),
          ],
        ],
      ),
    );
    final row = Padding(
      padding: const EdgeInsetsDirectional.only(end: _MoreSizes.headingEnd),
      child: Row(
        crossAxisAlignment: isBar ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Expanded(child: title),
          const SizedBox(width: _MoreSizes.buttonGap),
          buttons,
        ],
      ),
    );
    if (!isBar) return row;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: colors.outline.withValues(alpha: _MoreSizes.lineOpacity)),
        ),
      ),
      child: row,
    );
  }
}

/// The heading's small text buttons: Sort (primary text) and Show fewer (tonal fill). 36 dp
/// visible, 48 dp to tap.
class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.onPressed,
    this.label,
    this.icon,
    this.trailingIcon,
    this.isTonal = false,
  });

  final String? label;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool isTonal;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = isTonal ? colors.onSecondaryContainer : colors.primary;
    final text = label;
    return SizedBox(
      height: AppSizes.minTouchTarget,
      child: InkWell(
        onTap: onPressed,
        customBorder: const StadiumBorder(),
        child: Center(
          widthFactor: 1,
          child: Container(
            height: _MoreSizes.buttonHeight,
            padding: const EdgeInsets.symmetric(horizontal: _MoreSizes.buttonSidePadding),
            decoration: ShapeDecoration(
              color: isTonal ? colors.secondaryContainer : Colors.transparent,
              shape: const StadiumBorder(),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Icon(icon, size: _MoreSizes.buttonIcon, color: color),
                if (icon != null && text != null) const SizedBox(width: _MoreSizes.buttonGap),
                if (text != null)
                  Text(
                    text,
                    style: context.appText.tagChip.copyWith(
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: _MoreSizes.buttonGap),
                  Icon(trailingIcon, size: _MoreSizes.buttonIcon, color: color),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One style: name, family, song count. 56 dp high.
class _StyleRow extends StatelessWidget {
  const _StyleRow({required this.label, required this.isAnalysing, required this.onTap});

  final LabelWithCount label;
  final bool isAnalysing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final text = context.appText;
    final group = label.key.styleGroup;
    // Its own Material: the page's ColoredBox would hide the ink (spec §2 pressed state).
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _MoreSizes.rowMinHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.textSide,
              vertical: _MoreSizes.rowVertical,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        labelName(l10n, label.key),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.rowTitle.copyWith(color: colors.onSurface),
                      ),
                      if (group != null)
                        Text(
                          group,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: _MoreSizes.rowGap),
                Text(
                  labelSongCountText(l10n, label.songCount, isAnalysing: isAnalysing),
                  style: text.rowTrailing.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupHeading extends StatelessWidget {
  const _GroupHeading(this.group);
  final String group;

  @override
  Widget build(BuildContext context) => Padding(
    padding: _MoreSizes.groupHeadingPadding,
    child: Semantics(
      header: true,
      child: Text(group, style: context.appText.groupLabel.copyWith(color: context.colors.primary)),
    ),
  );
}
