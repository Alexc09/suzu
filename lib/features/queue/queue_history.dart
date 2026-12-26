import 'package:flutter/material.dart';

import '../../core/format/duration_format.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/row_highlight.dart';
import 'queue_row.dart';
import 'queue_view_model.dart';

/// The History button above Now playing (design `tonal-queue.js` render(), `.q-hist-btn`):
/// "12 songs before this one" with a chevron that turns over while the list is open, or a greyed
/// "No songs before this one". Not "played": the user can start in the middle of a list.
class QueueHistoryButton extends StatelessWidget {
  const QueueHistoryButton({
    super.key,
    required this.count,
    required this.isOpen,
    required this.onToggle,
  });

  final int count;
  final bool isOpen;
  final VoidCallback onToggle;

  static const EdgeInsetsDirectional _barPadding = EdgeInsetsDirectional.fromSTEB(
    AppSpacing.listSide,
    0,
    AppSpacing.listSide,
    AppSpacing.xs,
  );
  static const EdgeInsetsDirectional _buttonPadding = EdgeInsetsDirectional.fromSTEB(12, 0, 14, 0);
  static const double _iconSize = 20;
  static const double _disabledOpacity = 0.8;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = context.colors.onSurfaceVariant;
    final hasHistory = count > 0;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(color: color);
    final button = Material(
      type: MaterialType.transparency,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: hasHistory ? onToggle : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Padding(
            padding: _buttonPadding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(AppIcons.history, size: _iconSize, color: color),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    hasHistory ? l10n.queueHistory(count) : l10n.queueNoHistory,
                    style: style,
                  ),
                ),
                if (hasHistory) ...[
                  const SizedBox(width: AppSpacing.sm),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0,
                    duration: AppMotion.standard.settleDuration,
                    curve: AppMotion.standard.curve,
                    child: Icon(AppIcons.expandMore, size: _iconSize, color: color),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: _barPadding,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          button: hasHistory ? true : null,
          expanded: hasHistory ? isOpen : null,
          child: hasHistory ? button : Opacity(opacity: _disabledOpacity, child: button),
        ),
      ),
    );
  }
}

/// A song that played before the current one (`.qrow.hist`): dimmed, its length where the drag
/// handle would be; not draggable or swipeable. A tap plays it again.
class QueueHistoryRow extends StatelessWidget {
  const QueueHistoryRow({super.key, required this.entry, required this.onTap});

  final QueueEntry entry;
  final VoidCallback onTap;

  /// `.q-hist .qrow-main { opacity: .72 }`.
  static const double _dimmedOpacity = 0.72;
  static const EdgeInsetsDirectional _durationPadding = EdgeInsetsDirectional.only(
    start: AppSpacing.sm,
    end: AppSpacing.textSide,
  );

  @override
  Widget build(BuildContext context) {
    final song = entry.song;
    final colors = context.colors;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).queuePlaySong(song.title),
      excludeSemantics: true,
      child: Material(
        color: colors.surface,
        child: InkWell(
          overlayColor: WidgetStatePropertyAll(rowHighlightOf(context)),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
            child: Row(
              children: [
                Expanded(
                  child: Opacity(
                    opacity: _dimmedOpacity,
                    child: QueueSongMain(song: song),
                  ),
                ),
                Padding(
                  padding: _durationPadding,
                  child: Text(
                    formatSongDuration(Duration(milliseconds: song.durationMs)),
                    style: context.appText.rowTrailing.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Showing the last 30 of 41" under a History list that is cut short (`.q-more-note`).
class QueueHistoryNote extends StatelessWidget {
  const QueueHistoryNote({super.key, required this.shown, required this.total});

  final int shown;
  final int total;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    AppSpacing.xs,
    AppSpacing.textSide,
    AppSpacing.sm,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: _padding,
    child: Text(
      AppLocalizations.of(context).queueHistoryShowingLast(shown, total),
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: context.colors.onSurfaceVariant),
    ),
  );
}
