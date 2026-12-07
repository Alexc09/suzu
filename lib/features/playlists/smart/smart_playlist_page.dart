import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/selection/selectable_song_list.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/app_menu.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_skeleton.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/tab_page_scaffold.dart';
import '../../../data/providers.dart';
import '../playlist_widgets.dart';
import '../playlists_actions.dart';
import 'smart_navigation.dart';
import 'smart_playlist_data.dart';
import 'smart_widgets.dart';
import 'smart_wording.dart';
import '../../../core/shuffle/list_source.dart';

/// A smart playlist's songs (design `tonal-rules.js` `renderList`): its name, "Smart playlist ·
/// Built from rules you set", its rules as chips, Edit rules, the AI note when a rule uses AI
/// tags, then the bar (⋮, Shuffle, Play) and the songs by title. Redraws by itself when tags,
/// fixes, ratings, favourites or plays change; leaves when the playlist is deleted.
class SmartPlaylistPage extends ConsumerWidget {
  const SmartPlaylistPage({super.key, required this.playlistId});

  final int playlistId;

  /// For selection mode and the In-list Undo strip.
  static Object listKeyOf(int playlistId) => 'smart-$playlistId';

  /// `.rules { padding: 0 20px 16px; gap: 8px }`.
  static const double _rulesBottom = 16;

  /// `.sp-list-actions { padding: 0 20px 12px }`.
  static const double _editBottom = 12;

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
    return TabPageScaffold(
      title: name,
      slivers: [
        if (data == null)
          SliverToBoxAdapter(
            child: async.hasError
                ? LoadFailedState(onRetry: () => ref.invalidate(smartPageDataProvider(playlistId)))
                : const ListSkeleton(),
          )
        else ...[
          SliverToBoxAdapter(child: LargePageTitle(name, subtitle: l10n.smartPageSubtitle)),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.textSide,
                0,
                AppSpacing.textSide,
                _rulesBottom,
              ),
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final rule in data.playlist.playlist.rules)
                    if (rule.isReady) RuleChip(span: wording.ruleSpan(rule)),
                ],
              ),
            ),
          ),
          if (data.songs.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.textSide,
                  0,
                  AppSpacing.textSide,
                  _editBottom,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _EditRulesButton(playlistId: playlistId),
                ),
              ),
            ),
            if (data.playlist.playlist.usesAiTags)
              SliverToBoxAdapter(child: InfoLine(text: l10n.smartUsesAiTags, isOnPage: true)),
            SliverToBoxAdapter(child: _bar(context, ref, data)),
            SelectableSongList(
              listKey: listKeyOf(playlistId),
              songIds: data.playlist.songIds,
              child: SliverList.builder(
                itemCount: data.songs.length,
                itemBuilder: (context, index) => PlaylistSongRow(
                  song: data.songs[index],
                  onTap: () => _play(ref, data, startIndex: index),
                ),
              ),
            ),
          ] else ...[
            if (data.playlist.playlist.usesAiTags)
              SliverToBoxAdapter(child: InfoLine(text: l10n.smartUsesAiTags, isOnPage: true)),
            SliverToBoxAdapter(
              child: EmptyState(
                icon: AppIcons.filterAltOff,
                title: l10n.smartEmptyTitle,
                message: data.playlist.isSoFar ? l10n.smartAnalysisRunning : l10n.smartEmptyText,
                actions: [_EditRulesButton(playlistId: playlistId)],
              ),
            ),
          ],
        ],
      ],
    );
  }

  Widget _bar(BuildContext context, WidgetRef ref, SmartPageData data) {
    final l10n = AppLocalizations.of(context);
    final name = data.playlist.playlist.name;
    final count = data.songs.length;
    final shuffleSongs = ref.watch(playlistsActionsProvider).onShuffleSongs;
    final export = ref.watch(playlistsActionsProvider).onExportSmartPlaylist;
    final songIds = [for (final song in data.songs) song.songId];
    return SongListHeader(
      label: data.playlist.isSoFar ? l10n.smartMatchCountSoFar(count) : l10n.smartMatchCount(count),
      buttonLabel: l10n.play,
      buttonIcon: AppIcons.playArrow,
      onButton: () => _play(ref, data),
      onShuffle: shuffleSongs == null
          ? null
          : () => shuffleSongs(context, songIds, listName: name, source: ListSource.smartPlaylist),
      onShuffleOptions: shuffleSongs == null
          ? null
          : () => shuffleSongs(
              context,
              songIds,
              listName: name,
              withOptions: true,
              source: ListSource.smartPlaylist,
            ),
      moreLabel: l10n.playlistsMoreFor(name),
      onMore: (buttonContext) => showAppMenu(buttonContext, [
        AppMenuItem(
          icon: AppIcons.tune,
          label: l10n.smartEditRules,
          onSelected: () => openSmartBuilder(context, ref, playlistId: playlistId),
        ),
        AppMenuItem(
          icon: AppIcons.edit,
          label: l10n.smartRename,
          onSelected: () => openSmartBuilder(context, ref, playlistId: playlistId, focusName: true),
        ),
        if (export != null && count > 0)
          AppMenuItem(
            icon: AppIcons.fileExport,
            label: l10n.playlistsExport,
            onSelected: () => export(context, playlistId),
          ),
        AppMenuItem(
          icon: AppIcons.delete,
          label: l10n.smartDelete,
          onSelected: () => _delete(context, ref),
        ),
      ]),
    );
  }

  void _play(WidgetRef ref, SmartPageData data, {int startIndex = 0}) => ref
      .read(playlistsActionsProvider)
      .onPlaySongs(
        [for (final song in data.songs) song.songId],
        startIndex: startIndex,
        listName: data.playlist.playlist.name,
        source: ListSource.smartPlaylist,
      );

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final repository = ref.read(smartPlaylistRepositoryProvider);
    final deleted = await repository.delete(playlistId);
    if (deleted == null || !context.mounted) return;
    // The page leaves by itself once the playlist is gone (see the listener in build).
    showSmartDeletedSnackBar(context, repository, deleted);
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
