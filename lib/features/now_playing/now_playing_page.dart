import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/ai_tag_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/app_menu.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/playback/speed_pitch_controller.dart';
import 'cover_fit_layout.dart';
import 'lyrics/lyrics_mode_layout.dart';
import 'more_like_this_sheet.dart';
import 'now_playing_add.dart';
import 'now_playing_controls.dart';
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';
import 'sleep_timer/sleep_timer.dart';
import 'sleep_timer/sleep_timer_sheet.dart';
import 'song_info_sheet.dart';
import 'speed_pitch_badge.dart';
import 'speed_pitch_sheet.dart';
import 'song_tags_wording.dart';
import 'snack_bar_place.dart';

/// Now playing (spec §4.10): the big cover, its lyrics mode and the ⋮ menu (sleep timer, Song
/// info, Edit tags).
class NowPlayingPage extends ConsumerStatefulWidget {
  const NowPlayingPage({super.key, this.startsInLyrics = false});

  /// Opens in lyrics mode (a Lyrics result in Search).
  final bool startsInLyrics;

  /// A full-screen route that slides up from the bottom.
  static Route<void> route({bool startsInLyrics = false}) => MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => NowPlayingPage(startsInLyrics: startsInLyrics),
  );

  @override
  ConsumerState<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends ConsumerState<NowPlayingPage> {
  double _dragOffset = 0;

  /// The Lyrics quick action's state.
  late bool _isLyricsMode = widget.startsInLyrics;

  /// Where the cover and the lyrics are on screen; Now playing's snackbars float over them.
  Rect? _coverRect;
  Rect? _lyricsRect;

  /// Where the page's Scaffold is on screen; the snackbar margin counts from it.
  Rect? _pageRect;

  void _onPageRect(Rect rect) {
    if (mounted && rect != _pageRect) setState(() => _pageRect = rect);
  }

  void _onCoverRect(Rect rect) {
    if (mounted && rect != _coverRect) setState(() => _coverRect = rect);
  }

  void _onLyricsRect(Rect rect) {
    if (mounted && rect != _lyricsRect) setState(() => _lyricsRect = rect);
  }

  /// The theme with Now playing's snackbar place (see [nowPlayingSnackBarMargin]).
  ThemeData _themeWithSnackBarPlace(BuildContext context, ThemeData theme) {
    final art = _isLyricsMode ? _lyricsRect : _coverRect;
    final page = _pageRect;
    if (art == null || page == null) return theme;
    final base = theme.snackBarTheme.insetPadding ?? EdgeInsets.zero;
    return theme.copyWith(
      snackBarTheme: theme.snackBarTheme.copyWith(
        insetPadding: nowPlayingSnackBarMargin(
          art: art,
          page: page,
          media: MediaQuery.of(context),
          base: base.resolve(Directionality.of(context)),
        ),
      ),
    );
  }

  /// Dragging down at the top of the page pulls it down; far enough or fast enough closes it.
  bool _onScroll(ScrollNotification notification) {
    if (notification is OverscrollNotification &&
        notification.overscroll < 0 &&
        notification.dragDetails != null) {
      setState(() => _dragOffset -= notification.overscroll);
    } else if (notification is ScrollEndNotification && _dragOffset > 0) {
      final velocity = notification.dragDetails?.primaryVelocity ?? 0;
      if (_dragOffset > AppGestures.nowPlayingCloseDistance ||
          velocity > AppGestures.nowPlayingCloseVelocity) {
        Navigator.of(context).maybePop();
      }
      setState(() => _dragOffset = 0);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final songId = ref.watch(nowPlayingSongIdProvider);
    final l10n = AppLocalizations.of(context);
    // Back in lyrics mode goes back to the cover first, as Queue and Sound go back to Now playing
    // (review R2-E02).
    return PopScope(
      canPop: !_isLyricsMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _isLyricsMode) setState(() => _isLyricsMode = false);
      },
      child: Theme(
        data: _themeWithSnackBarPlace(context, Theme.of(context)),
        child: RectReporter(
          onRect: _onPageRect,
          child: Scaffold(
            body: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: AnimatedSlide(
                offset: Offset(0, _dragOffset / MediaQuery.sizeOf(context).height),
                duration: _dragOffset == 0 && !AppMotion.isReduced(context)
                    ? AppMotion.standard.settleDuration
                    : Duration.zero,
                curve: AppMotion.standard.curve,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SafeArea(
                      child: songId == null
                          ? Column(
                              children: [
                                const _Head(),
                                Expanded(
                                  child: Center(
                                    child: EmptyState(
                                      icon: AppIcons.musicNote,
                                      title: l10n.nowPlayingNothing,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : _NowPlayingBody(
                              songId: songId,
                              isLyricsMode: _isLyricsMode,
                              onToggleLyrics: () => setState(() => _isLyricsMode = !_isLyricsMode),
                              onCoverRect: _onCoverRect,
                              onLyricsRect: _onLyricsRect,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NowPlayingBody extends ConsumerWidget {
  const _NowPlayingBody({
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

  /// Lyrics on/off cross-fade (spec §1.7: other parts fade in late, 420 ms).
  static const Duration _lyricsSwitch = Duration(milliseconds: 420);

  /// The cover takes at most this share of the page's height.
  static const double _coverMaxHeightShare = 0.42;

  /// Below this the cover stops shrinking and the page scrolls instead (very small screens, big
  /// font sizes).
  static const double _coverMinSize = 160;

  /// Landscape: the share of the width for the head, cover and quick actions.
  static const double _landscapeLeftShare = 0.4;

  /// Landscape: the cover's smallest side before the page scrolls.
  static const double _landscapeCoverMinSize = 120;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quickActions = _QuickActions(
      songId: songId,
      isLyricsMode: isLyricsMode,
      onToggleLyrics: onToggleLyrics,
    );
    final isReduced = AppMotion.isReduced(context);
    return AnimatedSwitcher(
      duration: isReduced ? AppMotion.reducedMotionFade : _lyricsSwitch,
      switchInCurve: isReduced ? Curves.linear : const Interval(0.3, 1),
      child: isLyricsMode
          ? LyricsModeLayout(
              key: const ValueKey('lyrics'),
              songId: songId,
              head: const _Head(),
              titleRow: _TitleRow(songId: songId, isCompact: true),
              seekBar: const NowPlayingSeekBar(gapAbove: NowPlayingGaps.lyricsSeek),
              controls: const NowPlayingControls(),
              quickActions: quickActions,
              landscapeLeftShare: _landscapeLeftShare,
              onLyricsRect: onLyricsRect,
            )
          : _coverMode(context, ref, quickActions),
    );
  }

  Widget _coverMode(BuildContext context, WidgetRef ref, Widget quickActions) {
    final details = ref.watch(nowPlayingSongProvider(songId)).value;
    final isAiOn = ref.watch(aiEnabledProvider);
    final tags = details?.tags;
    final tagChip = isAiOn && tags != null
        ? AiTagChip(
            confidence: tags.chipConfidence,
            styleNames: tags.styleNames,
            onTap: () => showSongInfoSheet(context, songId),
          )
        : null;
    final pills = [
      if (isAiOn && tags != null)
        PillButton(
          label: AppLocalizations.of(context).nowPlayingMoreLikeThis,
          icon: AppIcons.autoAwesome,
          style: PillButtonStyle.tonal,
          onPressed: () => showMoreLikeThisSheet(context, songId),
        ),
      PillButton(
        label: AppLocalizations.of(context).nowPlayingSongInfo,
        icon: AppIcons.info,
        style: PillButtonStyle.outline,
        onPressed: () => showSongInfoSheet(context, songId),
      ),
    ];
    return LayoutBuilder(
      key: const ValueKey('cover'),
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

  /// The parts under the title in portrait: tags, seek bar, controls, pills and quick actions,
  /// with the design's gaps (`.np-tags`, `.seek`, `.np-controls`, `.np-actions`, `.np-quick`).
  List<Widget> _belowTitle(
    Widget quickActions,
    Widget? tagChip,
    List<Widget> pills,
  ) => [
    if (tagChip != null)
      Padding(
        padding: const EdgeInsetsDirectional.only(
          start: NowPlayingGaps.partInset,
          top: NowPlayingGaps.partInset,
        ),
        child: Align(alignment: AlignmentDirectional.centerStart, child: tagChip),
      ),
    const NowPlayingSeekBar(gapAbove: NowPlayingGaps.seek),
    const SizedBox(height: NowPlayingGaps.controls),
    const NowPlayingControls(),
    const SizedBox(height: NowPlayingGaps.pills),
    Row(
      children: [
        for (final (index, pill) in pills.indexed) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: pill),
        ],
      ],
    ),
    const SizedBox(height: NowPlayingGaps.quick),
    quickActions,
    const SizedBox(height: NowPlayingGaps.bottom),
  ];

  /// One column: head, cover, then title, seek bar, controls and quick actions.
  Widget _portrait(
    BoxConstraints constraints,
    Widget quickActions,
    Widget? tagChip,
    List<Widget> pills,
  ) {
    final width = constraints.maxWidth - 2 * NowPlayingGaps.pageSide;
    return CoverFitLayout(
      viewportHeight: constraints.maxHeight,
      maxCoverSize: min(constraints.maxHeight * _coverMaxHeightShare, width - 2 * NowPlayingGaps.coverSide),
      minCoverSize: _coverMinSize,
      gapAboveCover: AppSpacing.sm,
      gapBelowCover: 0,
      top: const _Head(),
      cover: RectReporter(
        onRect: onCoverRect,
        child: _Cover(songId: songId),
      ),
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
            child: _TitleRow(songId: songId),
          ),
          ..._belowTitle(quickActions, tagChip, pills),
        ],
      ),
    );
  }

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
              top: const _Head(),
              cover: RectReporter(
                onRect: onCoverRect,
                child: _Cover(songId: songId),
              ),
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
                _TitleRow(songId: songId),
                const SizedBox(height: AppSpacing.xs),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [?tagChip, ...pills],
                  ),
                ),
                const Spacer(),
                const NowPlayingSeekBar(gapAbove: 0),
                const SizedBox(height: AppSpacing.xs),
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

/// Now playing's gaps from the design (tonal-app.css `.np-*`, tonal-nowplaying.css).
abstract final class NowPlayingGaps {
  /// `.np-content` side padding.
  static const double pageSide = 16;

  /// The title, tags and seek bar sit 8 inside the page padding (`.np-meta`, `.np-tags`, `.seek`).
  static const double partInset = 8;

  /// `.np-cover-wrap { padding: 8px 8px 0 }`.
  static const double coverSide = 8;

  /// `.np-meta { padding-top: 20px }`.
  static const double title = 20;

  /// `.seek { padding-top: 14px }`; lyrics mode 6.
  static const double seek = 14;
  static const double lyricsSeek = 6;

  /// `.np-controls { padding-top: 10px }`, `.np-actions { padding-top: 14px }`,
  /// `.np-quick { padding-top: 10px }`, and 10 below the quick actions.
  static const double controls = 10;
  static const double pills = 14;
  static const double quick = 10;
  static const double bottom = 10;
}

/// The ⋮ menu in the head (design `#npMenu`): Sleep timer, Song info, and
/// Edit tags when the app wires the tag editor.
class _MenuButton extends ConsumerWidget {
  const _MenuButton({required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      tooltip: l10n.nowPlayingMenuLabel,
      icon: const Icon(AppIcons.moreVert),
      onPressed: () {
        final isTimerOn = ref.read(sleepTimerProvider).isOn;
        final openTagEditor = ref.read(nowPlayingMenuSeamsProvider).openTagEditor;
        showAppMenu(context, [
          AppMenuItem(
            icon: AppIcons.bedtime,
            label: isTimerOn ? l10n.sleepTimerMenuOn : l10n.sleepTimerTitle,
            onSelected: () => showSleepTimerSheet(context),
          ),
          AppMenuItem(
            icon: AppIcons.info,
            label: l10n.nowPlayingSongInfo,
            onSelected: () => showSongInfoSheet(context, songId),
          ),
          if (openTagEditor != null)
            AppMenuItem(
              icon: AppIcons.edit,
              label: l10n.tagEditorMenuItem,
              onSelected: () => openTagEditor(context, songId),
            ),
        ]);
      },
    );
  }
}

class _Head extends ConsumerWidget {
  const _Head();

  /// Spec §4.10 item 1: the head is 56 high, its parts 4 apart (`.np-head { gap: 4px }`).
  static const double _height = 56;
  static const double _gap = AppSpacing.xs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final songId = ref.watch(nowPlayingSongIdProvider);
    // Always shown; "Library" when the queue came from no named list (design default).
    final listName =
        ref.watch(nowPlayingSessionProvider.select((s) => s.listName)) ?? l10n.navLibrary;
    final shuffleKind = ref.watch(nowPlayingSessionProvider.select((s) => s.shuffleKind));
    // At least 56 high; grows at large text so "Playing from" and the list name never clip.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _height),
      child: Row(
        spacing: _gap,
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: l10n.nowPlayingClose,
            icon: const Icon(AppIcons.keyboardArrowDown),
          ),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  l10n.nowPlayingPlayingFrom,
                  style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                ),
                Text(
                  listName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NowPlayingText.listName.copyWith(color: colors.onSurface),
                ),
                if (shuffleKind != ShuffleKind.off) _ShuffleLine(kind: shuffleKind),
              ],
            ),
          ),
          const NowPlayingSpeedBadge(placeholder: SizedBox.shrink()),
          if (songId == null)
            const SizedBox(width: AppSizes.iconButton)
          else
            _MenuButton(songId: songId),
        ],
      ),
    );
  }
}

/// The third line under "Playing from": "Shuffle on" or "Shuffle by similarity on" (design
/// 2026-12-05, `.np-shuf`).
class _ShuffleLine extends StatelessWidget {
  const _ShuffleLine({required this.kind});

  final ShuffleKind kind;

  static const double _iconSize = 14;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final color = context.colors.onSurfaceVariant;
    final isSimilarity = kind == ShuffleKind.similarity;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(isSimilarity ? AppIcons.autoAwesome : AppIcons.shuffle, size: _iconSize, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            isSimilarity ? l10n.shuffleSimilarityOn : l10n.shuffleOn,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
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
    final appColors = context.appColors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest.shortestSide;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.large),
            boxShadow: appColors.shadows,
          ),
          child: SongCover(
            art: CoverArt(
              seedKey: '$songId',
              title: details?.song.title ?? '',
              artworkBytes: details?.artwork,
            ),
            size: size,
            radius: AppRadii.large,
          ),
        );
      },
    );
  }
}

class _TitleRow extends ConsumerWidget {
  const _TitleRow({required this.songId, this.isCompact = false});

  final int songId;

  /// Beside the small cover in lyrics mode.
  final bool isCompact;

  /// `.np-meta { gap: 8px }`: between the titles and the heart.
  static const double _heartGap = AppSpacing.sm;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final song = ref.watch(nowPlayingSongProvider(songId)).value?.song;
    final isFavourite = ref.watch(nowPlayingIsFavouriteProvider(songId)).value ?? false;
    final artist = shownArtist(song?.artist, l10n.unknownArtist);
    final (titleBase, artistBase, artistGap) = isCompact
        ? (AppLyricsText.compactTitle, AppLyricsText.compactArtist, 1.0)
        : (NowPlayingText.title, NowPlayingText.artist, 2.0);
    final titleStyle = titleBase.copyWith(color: colors.onSurface);
    final artistStyle = artistBase.copyWith(color: colors.onSurfaceVariant);
    final texts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          song?.title ?? '',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        ),
        SizedBox(height: artistGap),
        Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: artistStyle),
      ],
    );
    return Row(
      crossAxisAlignment: isCompact ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      children: [
        Expanded(
          child: isCompact
              ? texts
              : Stack(
                  children: [
                    // Under the big cover the block is always as high as a 2-line title and the
                    // artist, so the controls below keep their place when a 2-line title gives
                    // way to a 1-line one (review R1-A06). The spare line goes below the artist.
                    ExcludeSemantics(
                      child: Opacity(
                        opacity: 0,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('\n', maxLines: 2, style: titleStyle),
                            SizedBox(height: artistGap),
                            Text(' ', maxLines: 1, style: artistStyle),
                          ],
                        ),
                      ),
                    ),
                    texts,
                  ],
                ),
        ),
        const SizedBox(width: _heartGap),
        IconButton(
          onPressed: () async {
            final isNowFavourite = await ref
                .read(nowPlayingActionsProvider)
                .toggleFavourite(songId);
            if (!context.mounted) return;
            // No action on this pop-up (design `toggleLike`).
            showAppSnackBar(
              context,
              message: isNowFavourite
                  ? l10n.nowPlayingAddedToFavourites
                  : l10n.nowPlayingRemovedFromFavourites,
            );
          },
          tooltip: isFavourite ? l10n.nowPlayingRemoveFavourite : l10n.nowPlayingAddFavourite,
          icon: Icon(
            AppIcons.favorite,
            fill: isFavourite ? 1 : 0,
            color: isFavourite ? colors.primary : colors.onSurface,
          ),
        ),
      ],
    );
  }
}

/// The quick actions (design `.np-quick`): Add, Queue, Sound, Speed, Lyrics, spread over the
/// width, 4 inside the page padding.
class _QuickActions extends ConsumerWidget {
  const _QuickActions({
    required this.songId,
    required this.isLyricsMode,
    required this.onToggleLyrics,
  });

  final int songId;
  final bool isLyricsMode;
  final VoidCallback onToggleLyrics;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final host = ref.read(nowPlayingHostProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _QuickAction(
            icon: AppIcons.playlistAdd,
            label: l10n.nowPlayingAdd,
            semanticLabel: l10n.nowPlayingAddLabel,
            onTap: () => _add(context, ref),
          ),
          _QuickAction(
            icon: AppIcons.queueMusic,
            label: l10n.nowPlayingQueue,
            onTap: () => host.openQueue(context),
          ),
          _QuickAction(
            icon: AppIcons.equalizer,
            label: l10n.soundNowPlayingAction,
            onTap: () => host.openSound(context),
          ),
          const _SpeedQuickAction(),
          _QuickAction(
            icon: AppIcons.lyrics,
            label: l10n.nowPlayingLyrics,
            isSelected: isLyricsMode,
            onTap: onToggleLyrics,
          ),
        ],
      ),
    );
  }

  /// Add (design `addToLast`): one tap adds the song to the last-used playlist; the pop-up's
  /// Change opens "Add to playlist".
  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final openAddToPlaylist = ref.read(nowPlayingMenuSeamsProvider).openAddToPlaylist;
    final result = await ref.read(nowPlayingAddProvider)(songId);
    if (!context.mounted) return;
    final name = result.playlistName ?? l10n.nowPlayingFavourites;
    showAppSnackBar(
      context,
      message: result.wasAlreadyThere
          ? l10n.nowPlayingAlreadyIn(name)
          : l10n.nowPlayingAddedTo(name),
      actionLabel: l10n.nowPlayingAddChange,
      onUndo: openAddToPlaylist == null ? null : () => openAddToPlaylist(context, songId),
    );
  }
}

/// Speed: opens Speed and pitch; highlighted while either is changed (spec §4.10 item 8).
class _SpeedQuickAction extends ConsumerWidget {
  const _SpeedQuickAction();

  @override
  Widget build(BuildContext context, WidgetRef ref) => _QuickAction(
    icon: AppIcons.speed,
    label: AppLocalizations.of(context).nowPlayingSpeed,
    semanticLabel: AppLocalizations.of(context).speedPitchTitle,
    isHighlighted: !ref.watch(speedPitchProvider.select((v) => v.isNormal)),
    onTap: () => showSpeedPitchSheet(context),
  );
}

/// A Now playing quick action (spec §4.10 item 8, `.q-btn`): icon 22 over an 11 dp label, 2
/// apart, 60 wide, at least 52 high, radius 14.
class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.semanticLabel,
    this.isHighlighted = false,
    this.isSelected,
  });

  /// Spec §4.10 item 8: each quick action is 60 wide with a 22 dp icon.
  static const double _minWidth = 60;
  static const double _minHeight = 52;
  static const double _iconSize = 22;
  static const double _labelGap = 2;
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(14));

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// What the screen reader says, when it differs from [label] ("Speed and pitch").
  final String? semanticLabel;

  /// A filled `primary` icon and a bold label (Speed while speed or pitch is changed).
  final bool isHighlighted;

  /// For on/off actions (Lyrics): on gets a `secondaryContainer` background. Null for plain
  /// buttons.
  final bool? isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isOn = isSelected ?? false;
    return Semantics(
      button: true,
      toggled: isSelected,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      child: Material(
        color: isOn ? colors.secondaryContainer : Colors.transparent,
        borderRadius: _radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: _radius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _minWidth, minHeight: _minHeight),
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: _iconSize,
                    fill: isHighlighted ? 1 : 0,
                    color: isOn
                        ? colors.onSecondaryContainer
                        : isHighlighted
                        ? colors.primary
                        : colors.onSurface,
                  ),
                  const SizedBox(height: _labelGap),
                  Text(
                    label,
                    style: NowPlayingText.quickLabel.copyWith(
                      color: isOn
                          ? colors.onSecondaryContainer
                          : isHighlighted
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                      fontWeight: isHighlighted ? FontWeight.w600 : null,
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
