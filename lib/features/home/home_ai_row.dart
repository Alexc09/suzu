import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import 'home_song_strip.dart';
import 'home_state.dart';

/// An AI row on Home (spec §2 "AI row"): sparkle, title and one muted line, a collapse chevron
/// and ⋮ (Hide this row), then a strip of songs.
class HomeAiRow extends StatelessWidget {
  const HomeAiRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.songs,
    required this.isCollapsed,
    required this.onToggleCollapsed,
    required this.onHide,
    required this.onPlay,
    this.titleMaxLines = 1,
    this.onOpen,
  });

  final String title;
  final String subtitle;
  final List<HomeSong> songs;
  final bool isCollapsed;
  final VoidCallback onToggleCollapsed;
  final VoidCallback onHide;
  final void Function(int index) onPlay;
  final int titleMaxLines;

  /// Opens the row's song list; null when the title is not a link.
  final VoidCallback? onOpen;

  static const double _headerMinHeight = 56;
  static const double _collapsedTurns = -0.25;

  /// `.airow-head` padding 4 above and below; mix rows (2-line titles) 8 above and 6 below.
  static const EdgeInsetsDirectional _headerPadding = EdgeInsetsDirectional.fromSTEB(
    AppSpacing.textSide,
    AppSpacing.xs,
    AppSpacing.xs,
    AppSpacing.xs,
  );
  static const EdgeInsetsDirectional _mixHeaderPadding = EdgeInsetsDirectional.fromSTEB(
    AppSpacing.textSide,
    8,
    AppSpacing.xs,
    6,
  );

  /// `gap: 2` between the text, the chevron and ⋮; their icons are 20 (`.icon-btn.sm`).
  static const double _headerGap = 2;
  static const double _buttonIconSize = 20;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final duration = AppMotion.isReduced(context)
        ? AppMotion.reducedMotionFade
        : AppMotion.standard.settleDuration;
    final heading = Row(
      children: [
        Icon(AppIcons.autoAwesome, size: 16, fill: 1, color: colors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  maxLines: titleMaxLines,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(color: colors.onSurface),
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );
    final padding = titleMaxLines > 1 ? _mixHeaderPadding : _headerPadding;
    // The vertical padding sits inside the title's tap area, so the whole header height (at least
    // 56) is the tap target, not just the text lines.
    final headingArea = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _headerMinHeight),
      child: Padding(
        padding: EdgeInsets.only(top: padding.top, bottom: padding.bottom),
        child: Align(alignment: AlignmentDirectional.centerStart, child: heading),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(start: padding.start, end: padding.end),
          child: Row(
            children: [
              Expanded(
                child: onOpen == null
                    ? headingArea
                    : Pressable(onTap: onOpen, pressedScale: 1, child: headingArea),
              ),
              const SizedBox(width: _headerGap),
              IconButton(
                onPressed: onToggleCollapsed,
                tooltip: isCollapsed ? l10n.homeExpandRow(title) : l10n.homeCollapseRow(title),
                icon: AnimatedRotation(
                  turns: isCollapsed ? _collapsedTurns : 0,
                  duration: duration,
                  curve: AppMotion.standard.curve,
                  child: Icon(
                    AppIcons.expandMore,
                    size: _buttonIconSize,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: _headerGap),
              PopupMenuButton<VoidCallback>(
                tooltip: l10n.homeRowMoreFor(title),
                icon: Icon(
                  AppIcons.moreVert,
                  size: _buttonIconSize,
                  color: colors.onSurfaceVariant,
                ),
                onSelected: (action) => action(),
                itemBuilder: (context) => [
                  _menuItem(
                    context,
                    value: onHide,
                    icon: AppIcons.visibilityOff,
                    label: l10n.homeHideRow,
                  ),
                ],
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: AppMotion.standard.curve,
          alignment: Alignment.topCenter,
          child: isCollapsed
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: HomeSongStrip(songs: songs, onPlay: onPlay),
                ),
        ),
      ],
    );
  }

  /// The design's menu item (`.menu button`): 48 high, padding 0 16, icon 20 muted, 12 gap, 14 dp.
  static PopupMenuItem<VoidCallback> _menuItem(
    BuildContext context, {
    required VoidCallback value,
    required IconData icon,
    required String label,
  }) {
    final colors = context.colors;
    return PopupMenuItem(
      value: value,
      height: AppSizes.minTouchTarget,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          Icon(icon, size: _buttonIconSize, color: colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurface),
          ),
        ],
      ),
    );
  }
}
