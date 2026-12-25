import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/list_skeleton.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/tab_page_scaffold.dart';
import '../../../data/queries/library_song.dart';
import '../../../shared/song_lists/library_songs.dart';
import '../playlist_hero.dart';
import '../playlist_count.dart';
import '../playlist_menu.dart';
import '../playlist_songs.dart';
import '../playlist_widgets.dart';
import '../playlists_actions.dart';
import '../shown_songs.dart';
import 'smart_navigation.dart';
import 'smart_playlist_data.dart';
import 'smart_widgets.dart';
import 'smart_wording.dart';
import '../../../core/settings/ai_enabled.dart';
import '../../../core/shuffle/list_source.dart';

/// A smart playlist: its covers and name (design "Backdrop"), Edit rules and its rules in one row
/// that scrolls sideways, then its songs with Sort and Filter. Redraws by itself when tags, fixes, ratings,
/// favourites or plays change; leaves when the playlist is deleted. With an AI rule and the AI features
/// off it says so in place of the songs.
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
    final wording = SmartWording.of(context, ref);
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
    final key = (isSmart: true, id: playlistId);
    final shown = ref.watch(shownSongsProvider(key)).value;
    // An AI rule while the AI features are off: no songs, but its rules can be edited.
    final isOff =
        playlist != null && !playlist.playlist.worksWith(isAiOn: ref.watch(aiEnabledProvider));
    final songs = isOff ? const <LibrarySong>[] : data?.songs ?? const <LibrarySong>[];
    final songIds = isOff ? const <int>[] : shown?.songIds ?? const <int>[];
    final shuffleSongs = ref.watch(playlistsActionsProvider).onShuffleSongs;
    VoidCallback? shuffle({bool withOptions = false}) => shuffleAction(
      context,
      shuffleSongs,
      songIds,
      listName: name,
      source: ListSource.smartPlaylist,
      listId: playlistId,
      withOptions: withOptions,
    );
    // Without any music "No songs match" would blame the rules.
    final hasNoMusic = ref.watch(
      librarySongsProvider.select((songs) => songs.value?.isEmpty ?? false),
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
        count: playlist == null || shown == null || isOff
            ? ''
            : _countText(l10n, playlist.isSoFar, songs.length, shown),
        songs: songs,
        emptyIcon: AppIcons.filterAlt,
        onPlay: songIds.isEmpty ? null : () => _play(ref, name, songIds),
        hasShuffle: shuffleSongs != null,
        onShuffle: shuffle(),
        onShuffleOptions: shuffle(withOptions: true),
      ),
      slivers: [
        if (data == null || shown == null)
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
          if (isOff)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: AppIcons.filterAltOff,
                title: l10n.smartNeedsAiTitle,
                message: l10n.smartAiOffGroupNote,
                actions: [_EditRulesButton(playlistId: playlistId)],
              ),
            )
          else if (songs.isNotEmpty)
            PlaylistSongsSliver(
              playlist: key,
              listKey: listKeyOf(playlistId),
              shown: shown,
              onPlay: (index) => _play(ref, name, songIds, startIndex: index),
            )
          else if (hasNoMusic)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: AppIcons.libraryMusic,
                title: l10n.smartNoMusicTitle,
                message: l10n.smartNoMusicText,
                actions: [_EditRulesButton(playlistId: playlistId)],
              ),
            )
          else
            SliverToBoxAdapter(
              child: EmptyState(
                icon: AppIcons.filterAltOff,
                title: l10n.smartEmptyTitle,
                message:
                    wording.noMatchReason(
                      data.playlist.playlist.rules,
                      data.playlist.soFar,
                      waitingSongCount: data.playlist.waitingSongCount,
                      analysisText: l10n.smartAnalysisRunning,
                    ) ??
                    l10n.smartEmptyText,
                actions: [_EditRulesButton(playlistId: playlistId)],
              ),
            ),
          if (!isOff)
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
  String _countText(AppLocalizations l10n, bool isSoFar, int total, ShownSongs shown) {
    if (total > 0) return playlistCountText(l10n, total: total, shown: shown, isSoFar: isSoFar);
    return isSoFar ? l10n.smartCardCountSoFar(0) : l10n.smartCardCount(0);
  }

  void _play(WidgetRef ref, String name, List<int> songIds, {int startIndex = 0}) => ref
      .read(playlistsActionsProvider)
      .onPlaySongs(
        songIds,
        startIndex: startIndex,
        listName: name,
        source: ListSource.smartPlaylist,
        listId: playlistId,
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
