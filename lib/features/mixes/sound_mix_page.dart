import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/delete/delete_songs_seam.dart';
import '../../core/delete/in_list_undo.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/selection/selectable_song_list.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/list_skeleton.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/song_row.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/shuffle/shuffle_split_button.dart';
import '../../data/database/app_database.dart';
import '../../platform/artwork_cache.dart';
import 'mix_wording.dart';
import 'mixes_host.dart';
import 'mixes_view_model.dart';
import 'sound_mix_actions.dart';
import 'sound_mix_header.dart';

/// One sound mix (spec §4.3): its covers and guesses, Play and Shuffle, and every song.
class SoundMixPage extends ConsumerWidget {
  const SoundMixPage({super.key, required this.mixIndex});

  final int mixIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mixes = ref.watch(mixesViewModelProvider);
    final songs = ref.watch(soundMixSongsProvider(mixIndex));
    final mix = mixes.value?.mix(mixIndex);
    if (mixes.hasError || songs.hasError || (mixes.hasValue && mix == null)) {
      return Scaffold(
        appBar: PageBar(title: l10n.mixesAllTitle),
        body: Center(
          child: SingleChildScrollView(
            child: EmptyState(
              icon: AppIcons.errorIcon,
              title: l10n.mixesLoadError,
              actions: [
                PillButton(
                  label: l10n.mixesTryAgain,
                  icon: AppIcons.refresh,
                  style: PillButtonStyle.tonal,
                  onPressed: () {
                    ref.invalidate(mixesViewModelProvider);
                    ref.invalidate(soundMixSongsProvider(mixIndex));
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }
    final songList = songs.value;
    if (mix == null || songList == null) {
      return Scaffold(
        appBar: PageBar(title: l10n.mixesAllTitle),
        body: const SingleChildScrollView(child: ListSkeleton()),
      );
    }
    final listName = mix.fullTitle(l10n);
    final host = ref.read(mixesHostProvider);
    final songIds = [for (final song in songList) song.id];
    final listKey = ('mix', mixIndex);
    final withStrip = SongListWithStrip.of(ref, listKey, songIds);
    final undo = ref.watch(inListUndoProvider);
    return Scaffold(
      appBar: PageBar(title: mix.namesTitle(l10n)),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: SoundMixHeader(mix: mix)),
          SliverToBoxAdapter(
            child: _PlayRow(
              songCount: songList.length,
              onPlay: songIds.isEmpty ? null : () => host.playSongs(songIds, listName: listName),
              onShuffle: songIds.isEmpty
                  ? null
                  : () => host.shuffleSongs(context, songIds, listName: listName),
              onShuffleOptions: songIds.isEmpty
                  ? null
                  : () =>
                        host.shuffleSongs(context, songIds, listName: listName, withOptions: true),
            ),
          ),
          SelectableSongList(
            listKey: listKey,
            songIds: songIds,
            child: SliverList.builder(
              itemCount: withStrip.itemCount,
              itemBuilder: (context, itemIndex) {
                if (withStrip.isStrip(itemIndex)) return InListUndoStrip(undo: undo!);
                final index = withStrip.songIndex(itemIndex);
                return _MixSongRow(
                  song: songList[index],
                  onTap: () => host.playSongs(songIds, listName: listName, startIndex: index),
                );
              },
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.paddingOf(context).bottom + AppSpacing.xl),
          ),
        ],
      ),
    );
  }
}

class _PlayRow extends StatelessWidget {
  const _PlayRow({
    required this.songCount,
    required this.onPlay,
    required this.onShuffle,
    required this.onShuffleOptions,
  });

  final int songCount;
  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;
  final VoidCallback? onShuffleOptions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(AppSpacing.textSide, 8, AppSpacing.listSide, 8),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.songCount(songCount),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: context.colors.onSurface),
              ),
            ),
          ),
          ShuffleSplitButton(onShuffle: onShuffle, onOptions: onShuffleOptions),
          const SizedBox(width: AppSpacing.xs),
          PillButton(label: l10n.mixesPlay, icon: AppIcons.playArrow, onPressed: onPlay),
        ],
      ),
    );
  }
}

class _MixSongRow extends ConsumerWidget {
  const _MixSongRow({required this.song, required this.onTap});

  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isNowPlaying = ref.watch(
      mixesPlayerStateProvider.select((s) => s.value?.currentSongId == song.id),
    );
    final isPlaying =
        isNowPlaying &&
        ref.watch(mixesPlayerStateProvider.select((s) => s.value?.isPlaying ?? false));
    return SongRow(
      title: song.title,
      artist: song.artist,
      duration: Duration(milliseconds: song.durationMs),
      cover: CoverArt(
        seedKey: '${song.id}',
        title: song.title,
        artworkBytes: ref
            .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: mixArtworkPx)))
            .value,
      ),
      isNowPlaying: isNowPlaying,
      isPlaying: isPlaying,
      onTap: onTap,
      onMore: () => _showSongMenu(context, ref, l10n),
      songId: song.id,
    );
  }

  /// Play next · Add to end of queue · Delete from phone. [context] is the row's, inside its
  /// list, so a delete knows where the row was.

  Future<void> _showSongMenu(BuildContext context, WidgetRef ref, AppLocalizations l10n) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(context).context.findRenderObject()! as RenderBox;
    final topRight = box.localToGlobal(Offset(box.size.width, 0), ancestor: overlay);
    final deleteSongs = ref.read(deleteSongsProvider);
    final place = SelectableSongList.readPlaceOf(context);
    final picked = await showMenu<_MixSongChoice>(
      context: context,
      position: RelativeRect.fromLTRB(topRight.dx, topRight.dy, 0, 0),
      items: [
        PopupMenuItem(
          value: _MixSongChoice.playNext,
          child: ListTile(
            leading: const Icon(AppIcons.playlistPlay),
            title: Text(l10n.mixesPlayNext),
          ),
        ),
        PopupMenuItem(
          value: _MixSongChoice.addToEnd,
          child: ListTile(
            leading: const Icon(AppIcons.queueMusic),
            title: Text(l10n.mixesAddToEnd),
          ),
        ),
        PopupMenuItem(
          value: _MixSongChoice.deleteFromPhone,
          child: ListTile(leading: const Icon(AppIcons.delete), title: Text(l10n.deleteFromPhone)),
        ),
      ],
    );
    if (picked == null || !context.mounted) return;
    switch (picked) {
      case _MixSongChoice.playNext:
      case _MixSongChoice.addToEnd:
        await queueSongFromMix(
          context,
          ref,
          songId: song.id,
          playsNext: picked == _MixSongChoice.playNext,
        );
      case _MixSongChoice.deleteFromPhone:
        await deleteSongs(context, [song.id], place: place);
    }
  }
}

enum _MixSongChoice { playNext, addToEnd, deleteFromPhone }
