import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ai_tag_chip.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import 'cover_fit_layout.dart';
import 'cover_swap.dart';
import 'lyrics/lyrics_mode_layout.dart';
import 'more_like_this_sheet.dart';
import 'now_playing_controls.dart';
import 'now_playing_head.dart';
import 'now_playing_quick_actions.dart';
import 'now_playing_title.dart';
import 'now_playing_view_model.dart';
import 'snack_bar_place.dart';
import 'song_info_sheet.dart';
import 'song_tags_wording.dart';

/// Now playing's parts in one column, or two in landscape: with the big cover, or with the lyrics.
class NowPlayingBody extends ConsumerStatefulWidget {
  const NowPlayingBody({
    super.key,
    required this.songId,
    required this.isLyricsMode,
    required this.onToggleLyrics,
    required this.onCoverRect,
    required this.onLyricsRect,
  });

  final int songId;
  final bool isLyricsMode;
  final VoidCallback onToggleLyrics;
  final ValueChanged<Rect> onCoverRect;
  final ValueChanged<Rect> onLyricsRect;

  @override
  ConsumerState<NowPlayingBody> createState() => _NowPlayingBodyState();
}

class _NowPlayingBodyState extends ConsumerState<NowPlayingBody> with TickerProviderStateMixin {
  /// Below this the cover stops shrinking and the page scrolls instead (very small screens, big
  /// font sizes).
  static const double _coverMinSize = 160;

  /// Landscape: the share of the width for the head, cover and quick actions.
  static const double _landscapeLeftShare = 0.4;

  /// Landscape: the cover's smallest side before the page scrolls.
  static const double _landscapeCoverMinSize = 120;

  late final CoverSwap _swap = CoverSwap(this);

  @override
  void didUpdateWidget(NowPlayingBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isLyricsMode != widget.isLyricsMode) _swap.start(context);
  }

  @override
  void dispose() {
    _swap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quickActions = _swap.late(
      NowPlayingQuickActions(
        songId: widget.songId,
        isLyricsMode: widget.isLyricsMode,
        onToggleLyrics: widget.onToggleLyrics,
      ),
    );
    if (widget.isLyricsMode) {
      return LyricsModeLayout(
        songId: widget.songId,
        swap: _swap,
        head: _head(),
        titleRow: _swap.late(NowPlayingTitle(songId: widget.songId, isCompact: true)),
        seekBar: _swap.late(const NowPlayingSeekBar(gapAbove: NowPlayingGaps.lyricsSeek)),
        controls: const NowPlayingControls(),
        quickActions: quickActions,
        landscapeLeftShare: _landscapeLeftShare,
        onLyricsRect: widget.onLyricsRect,
      );
    }
    return _coverMode(context, quickActions);
  }

  Widget _head() => NowPlayingHead(
    menuButton: NowPlayingMenuButton(
      songId: widget.songId,
      isLyricsMode: widget.isLyricsMode,
      onToggleLyrics: widget.onToggleLyrics,
    ),
  );

  Widget _cover() => _swap.cover(
    RectReporter(
      onRect: (rect) {
        _swap.coverRect = rect;
        widget.onCoverRect(rect);
      },
      child: _Cover(songId: widget.songId),
    ),
  );

  Widget _coverMode(BuildContext context, Widget quickActions) {
    final l10n = AppLocalizations.of(context);
    final songId = widget.songId;
    final tags = ref.watch(nowPlayingSongProvider(songId)).value?.tags;
    final isAiOn = ref.watch(aiEnabledProvider);
    final tagChip = isAiOn && tags != null
        ? _ClearerBorders(
            child: AiTagChip(
              confidence: tags.chipConfidence,
              styleNames: tags.styleNames,
              onTap: () => showSongInfoSheet(this.context, songId),
            ),
          )
        : null;
    final pills = [
      if (isAiOn && tags != null)
        PillButton(
          label: l10n.nowPlayingMoreLikeThis,
          icon: AppIcons.autoAwesome,
          style: PillButtonStyle.tonal,
          onPressed: () => showMoreLikeThisSheet(this.context, songId),
        ),
      _ClearerBorders(
        child: PillButton(
          label: l10n.nowPlayingSongInfo,
          icon: AppIcons.info,
          style: PillButtonStyle.outline,
          onPressed: () => showSongInfoSheet(this.context, songId),
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final isLandscape = constraints.maxWidth > constraints.maxHeight;
        return SingleChildScrollView(
          // Always scrollable so a drag down at the top reaches the page's close gesture.
          physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isLandscape ? AppSpacing.xl : NowPlayingGaps.pageSide,
            ),
            child: isLandscape
                ? _landscape(constraints, quickActions, tagChip, pills)
                : _portrait(constraints, quickActions, tagChip, pills),
          ),
        );
      },
    );
  }

  /// One column: head, cover, then title, tags, seek bar, controls, pills and quick actions, with
  /// the design's gaps (`.np-*`, `.seek`).
  Widget _portrait(
    BoxConstraints constraints,
    Widget quickActions,
    Widget? tagChip,
    List<Widget> pills,
  ) => CoverFitLayout(
    viewportHeight: constraints.maxHeight,
    maxCoverSize: constraints.maxWidth - 2 * (NowPlayingGaps.pageSide + NowPlayingGaps.coverSide),
    minCoverSize: _coverMinSize,
    gapAboveCover: AppSpacing.sm,
    gapBelowCover: 0,
    top: _head(),
    cover: _cover(),
    bottom: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            NowPlayingGaps.partInset,
            NowPlayingGaps.title,
            AppSpacing.xs,
            0,
          ),
          child: _swap.late(NowPlayingTitle(songId: widget.songId)),
        ),
        if (tagChip != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: NowPlayingGaps.partInset,
              top: NowPlayingGaps.tagTouch,
            ),
            child: Align(alignment: AlignmentDirectional.centerStart, child: _swap.late(tagChip)),
          ),
        _swap.late(
          NowPlayingSeekBar(
            gapAbove: tagChip == null
                ? NowPlayingGaps.seek
                : NowPlayingGaps.seek - AiTagChip.touchRoom,
          ),
        ),
        const SizedBox(height: NowPlayingGaps.controls),
        const NowPlayingControls(),
        const SizedBox(height: NowPlayingGaps.pills),
        _swap.late(
          Row(
            children: [
              for (final (index, pill) in pills.indexed) ...[
                if (index > 0) const SizedBox(width: AppSpacing.sm),
                Expanded(child: pill),
              ],
            ],
          ),
        ),
        const SizedBox(height: NowPlayingGaps.quick),
        quickActions,
        const SizedBox(height: NowPlayingGaps.bottom),
      ],
    ),
  );

  /// Landscape (review R1-D02: every control was below the screen): the head, cover and quick
  /// actions on the left, the title, tags, seek bar and controls on the right, so all of it
  /// shows without scrolling. At big text sizes the page still scrolls.
  Widget _landscape(
    BoxConstraints constraints,
    Widget quickActions,
    Widget? tagChip,
    List<Widget> pills,
  ) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: constraints.maxHeight),
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: (constraints.maxWidth - 2 * AppSpacing.xl) * _landscapeLeftShare,
            child: CoverFitLayout(
              viewportHeight: constraints.maxHeight,
              maxCoverSize: constraints.maxHeight,
              minCoverSize: _landscapeCoverMinSize,
              gapAboveCover: 0,
              gapBelowCover: AppSpacing.sm,
              top: _head(),
              cover: _cover(),
              bottom: Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: quickActions,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xl),
          // The title at the top and the controls at the bottom, so neither moves when the tags
          // and buttons between them take one line or two.
          Expanded(
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.sm),
                _swap.late(NowPlayingTitle(songId: widget.songId)),
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _swap.late(
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [?tagChip, ...pills],
                    ),
                  ),
                ),
                const Spacer(),
                _swap.late(const NowPlayingSeekBar(gapAbove: NowPlayingGaps.landscapeSeek)),
                const SizedBox(height: NowPlayingGaps.landscapeControls),
                const NowPlayingControls(),
                const SizedBox(height: AppSpacing.md),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Now playing's gaps from the design (tonal-app.css `.np-*`, tonal-liquid.css, tonal-nowplaying.css).
abstract final class NowPlayingGaps {
  /// `.np-content` side padding.
  static const double pageSide = 16;

  /// The title, tags and seek bar sit 8 inside the page padding (`.np-meta`, `.np-tags`, `.seek`).
  static const double partInset = 8;

  /// `.np-cover-wrap { padding: 8px 8px 0 }`.
  static const double coverSide = 8;

  /// `.np-meta { padding-top: 20px }`.
  static const double title = 20;

  /// `.np-tags { padding-top: 8px }`, which the chip's own touch room takes up.
  static const double tagTouch = 8 - AiTagChip.touchRoom;

  /// `.seek { padding-top: 14px }`; lyrics mode 6.
  static const double seek = 14;
  static const double lyricsSeek = 6;

  /// Room for a finger above the line.
  static const double landscapeSeek = 12;

  /// `.lq .np-controls { margin-top: 16px }`. Play stands 4 out of the capsule on both sides.
  static const double controls = 16;
  static const double landscapeControls = 10;

  /// `.np-actions { padding-top: 14px }`, `.np-quick { padding-top: 10px }`, and 10 below the
  /// quick actions.
  static const double pills = 14;
  static const double quick = 10;
  static const double bottom = 10;
}

/// On the soft cover, the lines around "Song info" and the dashed tag are 34% text colour
/// (tonal-liquid.css `.lq .player :is(.pill-btn.outline, .tag-chip)`).
class _ClearerBorders extends StatelessWidget {
  const _ClearerBorders({required this.child});

  final Widget child;

  static const double _share = 0.34;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurface.withValues(alpha: _share);
    return Theme(
      data: theme.copyWith(
        colorScheme: theme.colorScheme.copyWith(outlineVariant: color),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: theme.outlinedButtonTheme.style?.copyWith(
            side: WidgetStatePropertyAll(BorderSide(color: color)),
          ),
        ),
      ),
      child: child,
    );
  }
}

/// The square cover, as big as [CoverFitLayout] makes it.
class _Cover extends ConsumerWidget {
  const _Cover({required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(nowPlayingSongProvider(songId)).value;
    return LayoutBuilder(
      builder: (context, constraints) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.large),
          boxShadow: context.appColors.shadows,
        ),
        child: SongCover(
          art: CoverArt(
            seedKey: '$songId',
            title: details?.song.title ?? '',
            artworkBytes: details?.artwork,
          ),
          size: constraints.biggest.shortestSide,
          radius: AppRadii.large,
        ),
      ),
    );
  }
}
