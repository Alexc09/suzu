import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/song_cover.dart';
import '../../data/database/app_database.dart';
import '../../platform/artwork_cache.dart';
import 'queue_view_model.dart';

/// Swipe this share of the row's width to remove it (spec §6.12).
const double queueSwipeRemoveFraction = 0.35;

/// Queue row sizes from the design (`tonal-queue.css` `.qrow-main`, `.qhandle`).
abstract final class QueueRowSizes {
  /// Space above and below the cover and text inside the 72 high row.
  static const double verticalPadding = 8;

  /// Cover to text.
  static const double coverGap = 14;

  /// After the text, before the ⋮ or the handle.
  static const double textEndPadding = 4;

  /// After the drag handle, at the row's end.
  static const double handleEndMargin = 4;
}

/// A queue row (spec §2 "Queue row"): cover 48, title, artist, ⋮ (Play next, Remove, Delete
/// from phone) and a drag handle. Long-press or the handle reorders; swiping left removes. The
/// menu and the screen reader's actions give the same choices without dragging.
class QueueRow extends StatefulWidget {
  const QueueRow({
    super.key,
    required this.index,
    required this.entry,
    required this.onTap,
    required this.onRemove,
    required this.onPlayNext,
    required this.onDelete,
  });

  final int index;
  final QueueEntry entry;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final VoidCallback onPlayNext;

  /// Delete from phone: the song's file, not just this queue entry.
  final VoidCallback onDelete;

  @override
  State<QueueRow> createState() => _QueueRowState();
}

class _QueueRowState extends State<QueueRow> {
  /// How far the row is swiped (0–1) and whether it passed the remove threshold.
  final ValueNotifier<DismissUpdateDetails?> _swipe = ValueNotifier(null);

  @override
  void dispose() {
    _swipe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final entry = widget.entry;
    final song = entry.song;
    final row = Material(
      color: colors.surface,
      child: InkWell(
        onTap: widget.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: QueueRowSizes.handleEndMargin),
            child: Row(
              children: [
                Expanded(child: QueueSongMain(song: song, hasAddedTag: entry.hasAddedTag)),
                PopupMenuButton<VoidCallback>(
                  tooltip: l10n.songMoreFor(song.title),
                  icon: Icon(AppIcons.moreVert, color: colors.onSurfaceVariant),
                  onSelected: (action) => action(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: widget.onPlayNext,
                      child: ListTile(
                        leading: const Icon(AppIcons.playlistPlay),
                        title: Text(l10n.queuePlayNext),
                      ),
                    ),
                    PopupMenuItem(
                      value: widget.onRemove,
                      child: ListTile(
                        leading: const Icon(AppIcons.removeCircleOutline),
                        title: Text(l10n.queueRemove),
                      ),
                    ),
                    PopupMenuItem(
                      value: widget.onDelete,
                      child: ListTile(
                        leading: const Icon(AppIcons.delete),
                        title: Text(l10n.deleteFromPhone),
                      ),
                    ),
                  ],
                ),
                ReorderableDragStartListener(
                  index: widget.index,
                  child: Semantics(
                    label: l10n.queueDragHandle(song.title),
                    child: SizedBox.square(
                      dimension: AppSizes.iconButton,
                      child: Icon(AppIcons.dragIndicator, color: colors.onSurfaceVariant),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return ReorderableDelayedDragStartListener(
      index: widget.index,
      child: Dismissible(
        key: ValueKey('dismiss-${entry.queueIndex}-${song.id}'),
        direction: DismissDirection.endToStart,
        dismissThresholds: const {DismissDirection.endToStart: queueSwipeRemoveFraction},
        onUpdate: (details) => _swipe.value = details,
        onDismissed: (_) => widget.onRemove(),
        background: _SwipeBackground(swipe: _swipe),
        child: row,
      ),
    );
  }
}

/// Cover, title and artist of a queue row, with the row's start and vertical padding
/// (`.qrow-main`). History rows use it too.
class QueueSongMain extends ConsumerWidget {
  const QueueSongMain({super.key, required this.song, this.hasAddedTag = false});

  final Song song;
  final bool hasAddedTag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.listSide,
        QueueRowSizes.verticalPadding,
        QueueRowSizes.textEndPadding,
        QueueRowSizes.verticalPadding,
      ),
      child: Row(
        children: [
          SongCover(
            art: CoverArt(
              seedKey: '${song.id}',
              title: song.title,
              artworkBytes: ref
                  .watch(
                    artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: queueArtworkPx)),
                  )
                  .value,
            ),
            size: AppSizes.queueCover,
            radius: AppRadii.smallCover,
          ),
          const SizedBox(width: QueueRowSizes.coverGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  song.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                ),
                Row(
                  children: [
                    if (hasAddedTag) ...[
                      const _AddedByYouTag(),
                      const SizedBox(width: _AddedByYouTag.gap),
                    ],
                    Flexible(
                      child: Text(
                        artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.appText.rowSubtitle.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The red layer under a row being swiped away (`.qrow-del`): a delete icon and "Remove". It
/// fades in from 35% as the row moves, and the icon grows once the swipe passes the threshold.
class _SwipeBackground extends StatelessWidget {
  const _SwipeBackground({required this.swipe});

  final ValueListenable<DismissUpdateDetails?> swipe;

  static const double _startOpacity = 0.35;
  static const double _armedIconScale = 1.25;
  static const double _iconTextGap = 8;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // `.qrow-del`: 650 14, no letter spacing.
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(
      fontWeight: AppFontWeights.semiBoldPlus,
      letterSpacing: 0,
      color: colors.onError,
    );
    return ValueListenableBuilder(
      valueListenable: swipe,
      builder: (context, details, child) => Opacity(
        opacity: _startOpacity + (details?.progress ?? 0).clamp(0.0, 1.0) * (1 - _startOpacity),
        child: ColoredBox(
          color: colors.error,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: AppSpacing.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AnimatedScale(
                  scale: details?.reached ?? false ? _armedIconScale : 1,
                  duration: AppMotion.bouncy.settleDuration,
                  curve: AppMotion.bouncy.curve,
                  child: Icon(AppIcons.delete, color: colors.onError),
                ),
                const SizedBox(width: _iconTextGap),
                child!,
              ],
            ),
          ),
        ),
      ),
      child: Text(AppLocalizations.of(context).queueRemove, style: style),
    );
  }
}

/// The small "Added by you" tag before the artist (`.q-tag`: 600 11/16, padding 1/6, radius 6,
/// `secondaryContainer`).
class _AddedByYouTag extends StatelessWidget {
  const _AddedByYouTag();

  static const double gap = 6;
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(6));

  // The design's 11/16 tag text has no theme token yet (tonal-queue.css:64).
  static const double _fontSize = 11;
  static const double _lineHeight = 16;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.secondaryContainer, borderRadius: _radius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          AppLocalizations.of(context).queueAddedByYouBadge,
          style: context.appText.rowSubtitle.copyWith(
            fontSize: _fontSize,
            height: _lineHeight / _fontSize,
            fontWeight: FontWeight.w600,
            color: colors.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}
