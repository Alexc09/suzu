import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/shuffle/list_source.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/smart_playlist_providers.dart';
import '../playlist_widgets.dart';
import '../playlists_actions.dart';
import 'smart_wording.dart';

/// The rule builder's live preview (design `.sp-preview`): "37 songs match" with a big number,
/// the first [previewCount] songs (tapping one plays the whole match list), "…and 32 more
/// songs"; or "No songs match" with what to do; or, in a library without songs, that there is no
/// music yet.
class SmartBuilderPreview extends ConsumerWidget {
  const SmartBuilderPreview({
    super.key,
    required this.matches,
    required this.library,
    required this.rules,
    required this.soFar,
    required this.listName,
    required this.playlistId,
  });

  final List<int> matches;
  final SmartLibrary library;
  final List<SmartRule> rules;

  /// Why more songs may match later; null: these are all.
  final SmartSoFar? soFar;

  /// What "Playing from" says when a preview song is played.
  final String listName;

  /// The smart playlist that is edited; null for a new one, which "Playing from" finds by its name
  /// once it is saved.
  final int? playlistId;

  /// The design shows the first 5 matching songs.
  static const int previewCount = 5;

  static const double _lineOpacity = 0.55;

  /// `.sp-count b`: Figtree 700 28/1, tabular.
  static const double _bigSize = 28;

  /// `.sp-count`: 15/22.
  static const double _countSize = 15;
  static const double _countLineHeight = 22;

  /// `.sp-more { padding: 6px 20px 4px }`.
  static const EdgeInsets _morePadding = EdgeInsets.fromLTRB(AppSpacing.textSide, 6, 20, 4);

  /// `.sp-empty { padding: 24px 32px }`: the `.empty` state (icon 40, 12, title, 8, text) with
  /// less room above and below.
  static const double _emptyTopBottom = 24;
  static const double _emptySide = 32;
  static const double _emptyIconSize = 40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final hasNoMusic = library.songs.isEmpty;
    final count = matches.length;
    final byId = {for (final song in library.songs) song.id: song};
    final shown = [for (final id in matches.take(previewCount)) ?byId[id]];
    final muted = textTheme.bodyMedium?.copyWith(
      fontSize: _countSize,
      height: _countLineHeight / _countSize,
      color: colors.onSurfaceVariant,
    );
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colors.outlineVariant.withValues(alpha: _lineOpacity)),
        ),
      ),
      child: Semantics(
        liveRegion: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Without any music "No songs match" would blame the rules.
            if (!hasNoMusic)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.textSide,
                  0,
                  AppSpacing.textSide,
                  AppSpacing.sm,
                ),
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: count == 0 ? l10n.smartNone : '$count',
                        style: textTheme.headlineMedium?.copyWith(
                          fontSize: _bigSize,
                          height: 1,
                          color: colors.onSurface,
                          fontFeatures: AppFonts.tabularFigures,
                        ),
                      ),
                      const TextSpan(text: ' '),
                      TextSpan(
                        text: soFar != null
                            ? l10n.smartPreviewMatchSoFar(count)
                            : l10n.smartPreviewMatch(count),
                      ),
                    ],
                  ),
                  style: muted,
                ),
              ),
            if (count == 0)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _emptySide,
                  vertical: _emptyTopBottom,
                ),
                child: Column(
                  children: [
                    Icon(
                      hasNoMusic ? AppIcons.libraryMusic : AppIcons.filterAltOff,
                      size: _emptyIconSize,
                      color: colors.primary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      hasNoMusic ? l10n.smartNoMusicTitle : l10n.smartNoMatchTitle,
                      textAlign: TextAlign.center,
                      style: context.appText.emptyStateTitle.copyWith(color: colors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      hasNoMusic
                          ? l10n.smartNoMusicText
                          : SmartWording.of(context, ref).noMatchReason(
                                  rules,
                                  soFar,
                                  waitingSongCount: library.progressions.waitingSongIds.length,
                                  analysisText: l10n.smartNoMatchTextSoFar,
                                ) ??
                                l10n.smartNoMatchText,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              )
            else ...[
              for (final (index, song) in shown.indexed)
                PlaylistSongRow(
                  song: song,
                  onTap: () => ref
                      .read(playlistsActionsProvider)
                      .onPlaySongs(
                        matches,
                        startIndex: index,
                        listName: listName,
                        source: ListSource.smartPlaylist,
                        listId: playlistId,
                      ),
                ),
              if (count > previewCount)
                Padding(
                  padding: _morePadding,
                  child: Text(
                    l10n.smartPreviewMore(count - previewCount),
                    style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
