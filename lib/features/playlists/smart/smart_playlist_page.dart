import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/selection/selectable_song_list.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_skeleton.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/tab_page_scaffold.dart';
import '../../../data/queries/library_song.dart';
import '../playlist_hero.dart';
import '../playlist_length.dart';
import '../playlist_menu.dart';
import '../playlist_widgets.dart';
import '../playlists_actions.dart';
import 'smart_navigation.dart';
import 'smart_playlist_data.dart';
import 'smart_widgets.dart';
import 'smart_wording.dart';
import '../../../core/shuffle/list_source.dart';

/// A smart playlist: its covers and name (design "Backdrop"), Edit rules and its rules in one row
/// that scrolls sideways, then its songs by title. Redraws by itself when tags, fixes, ratings,
/// favourites or plays change; leaves when the playlist is deleted.
class SmartPlaylistPage extends ConsumerWidget {
  const SmartPlaylistPage({super.key, required this.playlistId});

  final int playlistId;

  /// For selection mode and the In-list Undo strip.
  static Object listKeyOf(int playlistId) => 'smart-$playlistId';

  /// Design `.plh-rules { margin-top: -4px; padding: 12px 20px 6px; gap: 6px }`, less the 8 that
  /// Edit rules' touch area has above and below.
  static const EdgeInsets _rulesPadding = EdgeInsets.symmetric(horizontal: AppSpacing.textSide);
  static const double _rulesGap = 6;

  /// Design `.plh-note`.
  static const EdgeInsets _noteMargin = EdgeInsets.fromLTRB(20, 12, 20, 0);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final wording = SmartWording(l10n);
    final async = ref.watch(smartPageDataProvider(playlistId));
    ref.listen(smartPageDataProvider(playlistId), (_, next) {
      // Deleted (here, from the rule builder or elsewhere): take this page away, even when the
      // builder is still on top of it.
      final route = ModalRoute.of(context);
      if (next.hasValue && next.value == null && route != null && route.isActive) {
        Navigator.of(context).removeRoute(route);
      }
    });
    final data = async.value;
    final name = data?.playlist.playlist.name ?? '';
    final playlist = data?.playlist;
    final songs = data?.songs ?? const [];
    final songIds = [for (final song in songs) song.id];
    final shuffleSongs = ref.watch(playlistsActionsProvider).onShuffleSongs;
    VoidCallback? shuffle({bool withOptions = false}) => shuffleAction(
      context,
      shuffleSongs,
      songIds,
      listName: name,
      source: ListSource.smartPlaylist,
      withOptions: withOptions,
    );
    return TabPageScaffold(
      title: name,
      menuEntries: playlist == null
          ? const []
          : smartPlaylistMenuEntries(
              context,
              ref,
              playlistId: playlistId,
              name: name,
              songCount: songs.length,
              hasExport: songs.isNotEmpty,
              pageEntries: songListMenuEntries(
                l10n,
                ref,
                listKey: listKeyOf(playlistId),
                songIds: songIds,
                shuffleOptions: shuffle(withOptions: true),
              ),
            ),
      hero: playlistHero(
        context,
        name: name,
        count: playlist == null ? '' : _countText(l10n, playlist.isSoFar, songs),
        songs: songs,
        emptyIcon: AppIcons.filterAlt,
        onPlay: data == null || songs.isEmpty ? null : () => _play(ref, data),
        onShuffle: shuffle(),
        onShuffleOptions: shuffle(withOptions: true),
      ),
      slivers: [
        if (data == null)
          SliverToBoxAdapter(
            child: async.hasError
                ? LoadFailedState(onRetry: () => ref.invalidate(smartPageDataProvider(playlistId)))
                : const ListSkeleton(),
          )
        else ...[
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: _rulesPadding,
              child: Row(
                spacing: _rulesGap,
                children: [
                  _EditRulesChip(
                    onPressed: () => openSmartBuilder(context, ref, playlistId: playlistId),
                  ),
                  for (final rule in data.playlist.playlist.rules)
                    if (rule.isReady) RuleChip(span: wording.ruleSpan(rule)),
                ],
              ),
            ),
          ),
          if (songs.isNotEmpty)
            SelectableSongList(
              listKey: listKeyOf(playlistId),
              songIds: data.playlist.songIds,
              child: SliverList.builder(
                itemCount: songs.length,
                itemBuilder: (context, index) => PlaylistSongRow(
                  song: songs[index],
                  onTap: () => _play(ref, data, startIndex: index),
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: EmptyState(
                icon: AppIcons.filterAltOff,
                title: l10n.smartEmptyTitle,
                message: data.playlist.isSoFar ? l10n.smartAnalysisRunning : l10n.smartEmptyText,
                actions: [_EditRulesButton(playlistId: playlistId)],
              ),
            ),
          SliverToBoxAdapter(
            child: InfoLine(
              text: data.playlist.playlist.usesAiTags ? l10n.smartNoteAiTags : l10n.smartNote,
              margin: _noteMargin,
            ),
          ),
        ],
      ],
    );
  }

  /// "37 songs so far · 2 h 5 min", or "No songs match".
  String _countText(AppLocalizations l10n, bool isSoFar, List<LibrarySong> songs) {
    final count = isSoFar
        ? l10n.smartCardCountSoFar(songs.length)
        : l10n.smartCardCount(songs.length);
    return songs.isEmpty
        ? count
        : l10n.playlistsCountAndLength(count, playlistLength(l10n, totalDuration(songs)));
  }

  void _play(WidgetRef ref, SmartPageData data, {int startIndex = 0}) => ref
      .read(playlistsActionsProvider)
      .onPlaySongs(
        [for (final song in data.songs) song.id],
        startIndex: startIndex,
        listName: data.playlist.playlist.name,
        source: ListSource.smartPlaylist,
      );
}

/// "Edit rules" in front of the rules (design `.plh-edit`): 32 high with a 1 dp outline, 44 to tap.
class _EditRulesChip extends StatelessWidget {
  const _EditRulesChip({required this.onPressed});

  final VoidCallback onPressed;

  static const double _iconSize = 18;
  static const double _iconGap = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadii.chipRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouchTarget),
          child: Center(
            widthFactor: 1,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.sm, end: AppSpacing.md),
              decoration: BoxDecoration(
                border: Border.all(color: colors.outlineVariant),
                borderRadius: AppRadii.chipRadius,
              ),
              child: Row(
                children: [
                  Icon(AppIcons.tune, size: _iconSize, color: colors.primary),
                  const SizedBox(width: _iconGap),
                  Text(
                    AppLocalizations.of(context).smartEditRules,
                    style: context.appText.rowSubtitle.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "Edit rules": a small tonal button with the `tune` icon.
class _EditRulesButton extends ConsumerWidget {
  const _EditRulesButton({required this.playlistId});

  final int playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PillButton(
    label: AppLocalizations.of(context).smartEditRules,
    icon: AppIcons.tune,
    style: PillButtonStyle.tonal,
    isSmall: true,
    onPressed: () => openSmartBuilder(context, ref, playlistId: playlistId),
  );
}
