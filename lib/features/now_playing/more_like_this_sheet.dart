import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/config/tuning.dart';
import '../../data/providers.dart';
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';

/// Opens More like this for [songId] (spec §4.14).
Future<void> showMoreLikeThisSheet(BuildContext context, int songId) =>
    showAppBottomSheet<void>(
      context: context,
      builder: (_) => MoreLikeThisSheet(songId: songId),
    );

/// The start of the "Play more like this" queue, with "Play these next".
class MoreLikeThisSheet extends ConsumerWidget {
  const MoreLikeThisSheet({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final title =
        ref.watch(nowPlayingSongProvider(songId)).value?.song.title ?? '';
    final songs = ref.watch(moreLikeThisProvider(songId));
    final note = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    final host = ref.read(nowPlayingHostProvider);
    final words = ref.watch(tuningProvider).songTags;
    return BottomSheetFrame(
      title: l10n.nowPlayingMoreLikeThis,
      subtitle: l10n.nowPlayingMoreLikeSubtitle(title),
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
                pressedScale: 1,
                semanticLabel: l10n.nowPlayingPlaySong(row.song.title),
                onTap: () async {
                  await host.playAllNext([row.song.id]);
                  await ref.read(nowPlayingActionsProvider).next();
                  if (context.mounted) Navigator.of(context).pop();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xl,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      SongCover(
                        art: CoverArt(
                          seedKey: '${row.song.id}',
                          title: row.song.title,
                        ),
                        size: AppSizes.smallCover,
                        radius: AppRadii.smallCover,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              row.song.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.appText.rowTitle.copyWith(
                                color: colors.onSurface,
                              ),
                            ),
                            Text(
                              _closeness(l10n, words, row.similarity),
                              style: context.appText.rowSubtitle.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.sm,
                AppSpacing.xl,
                AppSpacing.md,
              ),
              child: Text(l10n.nowPlayingMoreLikeNote, style: note),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: PillButton(
                label: l10n.nowPlayingPlayTheseNext,
                onPressed: () async {
                  await host.playAllNext([
                    for (final row in value) row.song.id,
                  ]);
                  if (!context.mounted) return;
                  final messengerContext = Navigator.of(context).context;
                  Navigator.of(context).pop();
                  showAppSnackBar(
                    messengerContext,
                    message: l10n.nowPlayingUpNext(value.length),
                  );
                },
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
  String _closeness(
    AppLocalizations l10n,
    SongTagTuning words,
    double similarity,
  ) => similarity >= words.matchVeryCloseFrom
      ? l10n.nowPlayingVeryClose
      : similarity >= words.matchCloseFrom
      ? l10n.nowPlayingCloseMatch
      : l10n.nowPlayingLooselySimilar;
}
