import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/own_route.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/config/tuning.dart';
import '../../data/database/app_database.dart' show Song;
import '../../data/providers.dart';
import '../../platform/artwork_cache.dart';
import '../../platform/providers.dart';
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';

/// Opens More like this for [songId] (spec §4.14).
Future<void> showMoreLikeThisSheet(BuildContext context, int songId) => showAppBottomSheet<void>(
  context: context,
  builder: (_) => MoreLikeThisSheet(songId: songId),
);

/// The start of the "Play more like this" queue, with "Play these next".
class MoreLikeThisSheet extends ConsumerStatefulWidget {
  const MoreLikeThisSheet({super.key, required this.songId});

  final int songId;

  @override
  ConsumerState<MoreLikeThisSheet> createState() => _MoreLikeThisSheetState();
}

class _MoreLikeThisSheetState extends ConsumerState<MoreLikeThisSheet> with OneActionAtATime {
  Future<void> _playNext(List<int> songIds) async {
    final messengerContext = Navigator.of(context).context;
    await ref.read(nowPlayingHostProvider).playAllNext(songIds);
    if (!mounted || !messengerContext.mounted) return;
    final l10n = AppLocalizations.of(context);
    closeOwnRoute(context);
    showAppSnackBar(messengerContext, message: l10n.nowPlayingUpNext(songIds.length));
  }

  Future<void> _play(int songId) async {
    // Read first: the sheet may be closed before the song is in the queue.
    final player = ref.read(playerServiceProvider);
    await ref.read(nowPlayingHostProvider).playAllNext([songId]);
    // The song may have begun by itself while the sheet was open: it goes on.
    if ((await player.getState()).currentSongId != songId) await player.skipToNext();
    if (mounted) closeOwnRoute(context);
  }

  @override
  Widget build(BuildContext context) {
    final songId = widget.songId;
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final title = ref.watch(songRowProvider(songId)).value?.title ?? '';
    final songs = ref.watch(moreLikeThisProvider(songId));
    final note = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    final words = ref.watch(tuningProvider).songTags;
    return BottomSheetFrame(
      title: l10n.nowPlayingMoreLikeThis,
      subtitle: l10n.nowPlayingMoreLikeSubtitle(title),
      // Design `.sheet-actions`: full width, once the list is there.
      footer: switch (songs) {
        AsyncData(:final value) when value.isNotEmpty => SheetActions(
          children: [
            PillButton(
              label: l10n.nowPlayingPlayTheseNext,
              icon: AppIcons.playlistPlay,
              onPressed: () => runAlone(() => _playNext([for (final row in value) row.song.id])),
            ),
          ],
        ),
        _ => null,
      },
      child: switch (songs) {
        AsyncData(:final value) when value.isEmpty => Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Text(l10n.nowPlayingMoreLikeNone, style: note),
        ),
        AsyncData(:final value) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final row in value)
              Pressable(
                isButton: true,
                pressedScale: 1,
                // The title is in here, so the row itself reads only the closeness.
                semanticLabel: l10n.nowPlayingPlaySong(row.song.title),
                onTap: () => runAlone(() => _play(row.song.id)),
                child: _MoreLikeRow(
                  song: row.song,
                  closeness: _closeness(l10n, words, row.similarity),
                ),
              ),
          ],
        ),
        AsyncError() => Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Text(l10n.nowPlayingMoreLikeError, style: note),
        ),
        _ => const ListSkeleton(rowCount: 5),
      },
    );
  }

  /// Closeness words (spec §4.14), cut-offs from tuning.json `songTags`.
  String _closeness(AppLocalizations l10n, SongTagTuning words, double similarity) =>
      similarity >= words.matchVeryCloseFrom
      ? l10n.nowPlayingVeryClose
      : similarity >= words.matchCloseFrom
      ? l10n.nowPlayingCloseMatch
      : l10n.nowPlayingLooselySimilar;
}

/// Cover size asked for a More like this row (52 dp at up to 3x).
const int moreLikeThisArtworkPx = 156;

/// A song row (design `.row`): min height 72, padding 8 16, gap 14, the
/// song's real cover 52 with radius 12.
class _MoreLikeRow extends ConsumerWidget {
  const _MoreLikeRow({required this.song, required this.closeness});

  final Song song;
  final String closeness;

  static const double _coverGap = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final artwork = ref
        .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: moreLikeThisArtworkPx)))
        .value;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.songRowMinHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
        child: Row(
          children: [
            SongCover(
              art: CoverArt(seedKey: '${song.id}', title: song.title, artworkBytes: artwork),
              size: AppSizes.rowCover,
              radius: AppRadii.cover,
            ),
            const SizedBox(width: _coverGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Text(
                      song.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                    ),
                  ),
                  Text(
                    closeness,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
