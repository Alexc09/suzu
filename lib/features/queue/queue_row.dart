import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/song_cover.dart';
import '../../platform/artwork_cache.dart';
import 'queue_view_model.dart';

/// Swipe this share of the row's width to remove it (spec §6.12).
const double queueSwipeRemoveFraction = 0.35;

/// A queue row (spec §2 "Queue row"): cover 48, title, artist, ⋮ (Play next, Remove, Delete
/// from phone) and a drag
/// handle. Long-press or the handle reorders; swiping left removes. The menu and the screen
/// reader's actions give the same choices without dragging.
class QueueRow extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final song = entry.song;
    final artist = shownArtist(song.artist, l10n.unknownArtist);
    final row = Material(
      color: colors.surface,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.listSide),
            child: Row(
              children: [
                SongCover(
                  art: CoverArt(
                    seedKey: '${song.id}',
                    title: song.title,
                    artworkBytes: ref
                        .watch(
                          artworkProvider((
                            mediaStoreId: song.mediaStoreId,
                            sizePx: queueArtworkPx,
                          )),
                        )
                        .value,
                  ),
                  size: AppSizes.queueCover,
                  radius: AppRadii.smallCover,
                ),
                const SizedBox(width: AppSpacing.md),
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
                          if (entry.isAddedByYou) ...[
                            const _AddedByYouBadge(),
                            const SizedBox(width: AppSpacing.xs + 2),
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
                PopupMenuButton<VoidCallback>(
                  tooltip: l10n.songMoreFor(song.title),
                  icon: Icon(AppIcons.moreVert, color: colors.onSurfaceVariant),
                  onSelected: (action) => action(),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: onPlayNext,
                      child: ListTile(
                        leading: const Icon(AppIcons.playlistPlay),
                        title: Text(l10n.queuePlayNext),
                      ),
                    ),
                    PopupMenuItem(
                      value: onRemove,
                      child: ListTile(
                        leading: const Icon(AppIcons.removeCircleOutline),
                        title: Text(l10n.queueRemove),
                      ),
                    ),
                    PopupMenuItem(
                      value: onDelete,
                      child: ListTile(
                        leading: const Icon(AppIcons.delete),
                        title: Text(l10n.deleteFromPhone),
                      ),
                    ),
                  ],
                ),
                ReorderableDragStartListener(
                  index: index,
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
      index: index,
      child: Dismissible(
        key: ValueKey('dismiss-${entry.queueIndex}-${song.id}'),
        direction: DismissDirection.endToStart,
        dismissThresholds: const {DismissDirection.endToStart: queueSwipeRemoveFraction},
        onDismissed: (_) => onRemove(),
        background: ColoredBox(
          color: colors.errorContainer,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.xl),
              child: Text(
                l10n.queueRemove,
                style: textTheme.labelLarge?.copyWith(color: colors.onErrorContainer),
              ),
            ),
          ),
        ),
        child: row,
      ),
    );
  }
}

/// The small "Added by you" tag before the artist (spec §2 "Queue row": `secondaryContainer`,
/// radius 6). The spec's 11 dp text has no theme token yet, so it uses `labelSmall` (12).
class _AddedByYouBadge extends StatelessWidget {
  const _AddedByYouBadge();

  static const BorderRadius _radius = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.secondaryContainer, borderRadius: _radius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          AppLocalizations.of(context).queueAddedByYouBadge,
          style: Theme.of(
            context,
          ).textTheme.labelSmall?.copyWith(color: colors.onSecondaryContainer),
        ),
      ),
    );
  }
}
