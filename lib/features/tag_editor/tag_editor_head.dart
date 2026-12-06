import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/song_cover.dart';
import '../../platform/artwork_cache.dart';
import 'edited_song.dart';
import 'tag_editor_view_model.dart';

/// Covers in the head: 64 for one song, 56 stacked for several (design `.te-head`, `.te-stack`).
const double _singleCoverSize = 64;
const double _stackCoverSize = 56;
const double _stackWidth = 76;
const double _stackStep = 10;
const int _stackedCovers = 3;

/// How many song titles the head lists before "Show all N songs".
const int headSongsShown = 4;

class _Cover extends ConsumerWidget {
  const _Cover(this.song, this.size);

  final EditedSong song;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final artwork = ref
        .watch(
          artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: (size * pixelRatio).round())),
        )
        .value;
    return SongCover(
      art: CoverArt(seedKey: '${song.songId}', title: song.listTitle, artworkBytes: artwork),
      size: size,
      radius: size >= _singleCoverSize ? 14 : AppRadii.cover,
    );
  }
}

/// The page head: one song's cover, title and file name, or for several songs stacked covers,
/// "N songs", the list name and the first titles.
class TagEditorHead extends ConsumerWidget {
  const TagEditorHead({super.key, required this.request});

  final TagEditorRequest request;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final state = ref.watch(tagEditorViewModelProvider(request));
    final songs = state.songs;
    if (songs.isEmpty) return const SizedBox.shrink();
    final isMany = songs.length > 1;
    final titleStyle = context.appText.cardTitle.copyWith(color: colors.onSurface);
    final subStyle = context.appText.note.copyWith(color: colors.onSurfaceVariant);
    final shownSongs = state.isSongListExpanded ? songs : songs.take(headSongsShown);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            AppSpacing.xs,
            AppSpacing.textSide,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              if (isMany)
                SizedBox(
                  width: _stackWidth,
                  height: _singleCoverSize,
                  child: Stack(
                    children: [
                      for (final (index, song)
                          in songs.take(_stackedCovers).indexed.toList().reversed)
                        Positioned(
                          left: index * _stackStep,
                          top: 4,
                          child: Transform.scale(
                            scale: 1 - index * 0.08,
                            child: _Cover(song, _stackCoverSize),
                          ),
                        ),
                    ],
                  ),
                )
              else
                _Cover(songs.single, _singleCoverSize),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMany ? l10n.tagEditorSongCount(songs.length) : songs.single.listTitle,
                      style: titleStyle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isMany
                          ? request.listName ?? l10n.tagEditorPickedSongs
                          : songs.single.fileName,
                      style: subStyle,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (isMany) ...[
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(40, 0, AppSpacing.textSide, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final song in shownSongs) Text('• ${song.listTitle}', style: subStyle),
              ],
            ),
          ),
          if (songs.length > headSongsShown)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm),
              child: TextButton(
                onPressed: ref.read(tagEditorViewModelProvider(request).notifier).toggleSongList,
                child: Text(
                  state.isSongListExpanded
                      ? l10n.tagEditorShowFewer
                      : l10n.tagEditorShowAllSongs(songs.length),
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// The green "A backup is kept" card (`.te-safe`), also used in the sheets.
class TagBackupNote extends StatelessWidget {
  const TagBackupNote({super.key, required this.title, required this.body, this.margin});

  final String title;
  final String body;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = colors.onSecondaryContainer;
    return Container(
      margin:
          margin ??
          const EdgeInsets.symmetric(horizontal: AppSpacing.listSide, vertical: AppSpacing.sm),
      padding: const EdgeInsets.fromLTRB(18, AppSpacing.lg, 18, AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: AppRadii.cardRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(AppIcons.verifiedUser, size: 26, color: isDark ? textColor : colors.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(color: textColor),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(body, style: context.appText.note.copyWith(color: textColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
