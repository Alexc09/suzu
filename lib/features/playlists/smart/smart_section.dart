import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/shuffle/list_source.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/pressable.dart';
import '../../../data/smart_playlist_providers.dart';
import '../playlist_menu.dart';
import '../playlist_row_gestures.dart';
import '../playlists_actions.dart';
import 'cover_stack.dart';
import 'smart_navigation.dart';
import 'smart_playlist_data.dart';
import 'smart_wording.dart';

/// The Smart playlists section at the end of the Playlists tab (design `tonal-rules.js`
/// `smartPlaylistsHTML`): heading, "Built from rules you set.", the New smart playlist row
/// ([newRow], built by the tab like its other rows), then one card per smart playlist in
/// creation order. The tab leaves it out while the AI features are off.
class SmartPlaylistsSection extends ConsumerWidget {
  const SmartPlaylistsSection({super.key, required this.newRow});

  final Widget newRow;

  /// `.sec-title` with `padding-top: 20px` inline: 20 20 12; `.large-sub` lifts 8 into it.
  static const double _headingTop = 20;
  static const double _subLift = 8;
  static const double _headingBottom = 12;
  static const double _subBottom = 18;

  /// `.sp-new { margin-bottom: 8px }`.
  static const double _newRowBottom = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final playlists = ref.watch(smartPlaylistSongsProvider).value ?? const [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            _headingTop,
            AppSpacing.textSide,
            _headingBottom - _subLift,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l10n.smartSectionTitle,
              style: textTheme.titleLarge?.copyWith(color: colors.onSurface),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.textSide,
            0,
            AppSpacing.textSide,
            _subBottom,
          ),
          child: Text(
            l10n.smartSectionSubtitle,
            style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: _newRowBottom),
          child: newRow,
        ),
        for (final playlist in playlists) SmartPlaylistCard(playlist: playlist),
      ],
    );
  }
}

/// One smart playlist on the Playlists tab (design `.mix`): two covers, the name, its rules in
/// plain words and its count. Hold it for its menu, tap its covers to play it, tap the rest to open
/// it.
class SmartPlaylistCard extends ConsumerWidget {
  const SmartPlaylistCard({super.key, required this.playlist});

  final SmartPlaylistSongs playlist;

  /// `.mix { margin: 0 16px 10px; padding: 14px; gap: 14px }`.
  static const double _bottomMargin = 10;
  static const double _padding = 14;
  static const double _gap = 14;

  /// `.mix-main b`: Figtree 650 16/21.
  static const double _nameSize = 16;
  static const double _nameLineHeight = 21;
  static const double _rulesTop = 2;

  /// Design `.pm-wrap > .pm-cover`: 72 × 72, 22 from the side of the screen (6 from the card's).
  static const double _playStart = 6;
  static const Size _playSize = Size(72, 72);

  static const double _countTop = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final text = context.appText;
    final textTheme = Theme.of(context).textTheme;
    final wording = SmartWording(l10n);
    final songsById = ref.watch(presentSongsByIdProvider).value ?? const {};
    final count = playlist.songCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.listSide,
        0,
        AppSpacing.listSide,
        _bottomMargin,
      ),
      child: HoldMenu(
        entries: (_) => smartPlaylistMenuEntries(
          context,
          ref,
          playlistId: playlist.playlist.id,
          name: playlist.playlist.name,
          songCount: count,
        ),
        coverStart: _playStart,
        cover: CoverPlayButton(
          name: playlist.playlist.name,
          size: _playSize,
          onPlay: () => playWholePlaylist(
            context,
            ref.read(playlistsActionsProvider).onPlaySongs,
            playlist.songIds,
            name: playlist.playlist.name,
            source: ListSource.smartPlaylist,
            listId: playlist.playlist.id,
          ),
        ),
        child: Material(
          color: colors.surfaceContainer,
          borderRadius: AppRadii.cardRadius,
          child: Pressable(
            onTap: () => openSmartPlaylistPage(context, playlist.playlist.id),
            borderRadius: AppRadii.cardRadius,
            child: Padding(
              padding: const EdgeInsets.all(_padding),
              child: Row(
                children: [
                  if (count == 0)
                    Container(
                      width: CoverStackSizes.smartCard.box,
                      height: CoverStackSizes.smartCard.box,
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(AppRadii.cover),
                      ),
                      child: Icon(AppIcons.filterAlt, color: colors.onSecondaryContainer),
                    )
                  else
                    CoverStack(
                      songs: [for (final id in playlist.songIds.take(8)) ?songsById[id]],
                      sizes: CoverStackSizes.smartCard,
                      ringColor: colors.surfaceContainer,
                    ),
                  const SizedBox(width: _gap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          playlist.playlist.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            fontSize: _nameSize,
                            height: _nameLineHeight / _nameSize,
                            color: colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: _rulesTop),
                        Text(
                          wording.rulesText(playlist.playlist.rules),
                          style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                        ),
                        const SizedBox(height: _countTop),
                        Text(
                          playlist.isSoFar
                              ? l10n.smartCardCountSoFar(count)
                              : l10n.smartCardCount(count),
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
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
