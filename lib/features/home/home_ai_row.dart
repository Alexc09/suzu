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
                  style: textTheme.titleSmall?.copyWith(
                    color: colors.onSurface,
                  ),
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _headerMinHeight),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.textSide,
              end: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: onOpen == null
                      ? heading
                      : Pressable(
                          onTap: onOpen,
                          pressedScale: 1,
                          // The whole header height is the tap target, not just the text lines.
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: _headerMinHeight,
                            ),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: heading,
                            ),
                          ),
                        ),
                ),
                IconButton(
                  onPressed: onToggleCollapsed,
                  tooltip: isCollapsed
                      ? l10n.homeExpandRow(title)
                      : l10n.homeCollapseRow(title),
                  icon: AnimatedRotation(
                    turns: isCollapsed ? _collapsedTurns : 0,
                    duration: duration,
                    curve: AppMotion.standard.curve,
                    child: const Icon(AppIcons.expandMore),
                  ),
                ),
                PopupMenuButton<VoidCallback>(
                  tooltip: l10n.homeRowMoreFor(title),
                  icon: Icon(AppIcons.moreVert, color: colors.onSurfaceVariant),
                  onSelected: (action) => action(),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: onHide,
                      child: ListTile(
                        leading: const Icon(AppIcons.visibilityOff),
                        title: Text(l10n.homeHideRow),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: duration,
          curve: AppMotion.standard.curve,
          alignment: Alignment.topCenter,
          child: isCollapsed
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: HomeSongStrip(songs: songs, onPlay: onPlay),
                ),
        ),
      ],
    );
  }
}
