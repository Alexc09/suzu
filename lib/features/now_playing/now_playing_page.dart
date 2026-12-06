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
import '../../core/widgets/undo_snackbar.dart';
import '../../data/playback/speed_pitch_controller.dart';
import 'cover_fit_layout.dart';
import 'lyrics/lyrics_mode_layout.dart';
import 'more_like_this_sheet.dart';
import 'now_playing_controls.dart';
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';
import 'song_info_sheet.dart';
import 'speed_pitch_badge.dart';
import 'speed_pitch_sheet.dart';
import 'song_tags_wording.dart';
import 'snack_bar_place.dart';

/// Drag-down-to-close thresholds (spec §6.12).
abstract final class NowPlayingDrag {
  static const double closeDistance = 140;

  /// dp per second (0.55 dp/ms).
  static const double closeVelocity = 550;
}

/// Now playing, default "Big cover" style (spec §4.10), with its lyrics mode. Sound and the
/// sleep timer come in later milestones, so their buttons are left out.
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

  /// The Lyrics quick action's state; each opening starts without lyrics (design `beforeOpen`).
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
  ThemeData _themeWithSnackBarPlace(BuildContext context) {
    final theme = Theme.of(context);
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
      if (_dragOffset > NowPlayingDrag.closeDistance || velocity > NowPlayingDrag.closeVelocity) {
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
        data: _themeWithSnackBarPlace(context),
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
                child: SafeArea(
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
    final l10n = AppLocalizations.of(context);
    final host = ref.read(nowPlayingHostProvider);
    final quickActions = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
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
              seekBar: const NowPlayingSeekBar(),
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
      builder: (context, constraints) => SingleChildScrollView(
        // Always scrollable so a drag down at the top reaches the page's close gesture.
        physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: constraints.maxWidth > constraints.maxHeight
              ? _landscape(constraints, quickActions, tagChip, pills)
              : _portrait(constraints, quickActions, tagChip, pills),
        ),
      ),
    );
  }

  /// One column: head, cover, then title, seek bar, controls and quick actions.
  Widget _portrait(
    BoxConstraints constraints,
    Widget quickActions,
    Widget? tagChip,
    List<Widget> pills,
  ) => CoverFitLayout(
    viewportHeight: constraints.maxHeight,
    maxCoverSize: constraints.maxHeight * _coverMaxHeightShare,
    minCoverSize: _coverMinSize,
    gapAboveCover: AppSpacing.sm,
    gapBelowCover: AppSpacing.xl,
    top: const _Head(),
    cover: RectReporter(
      onRect: onCoverRect,
      child: _Cover(songId: songId),
    ),
    bottom: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _TitleRow(songId: songId),
        if (tagChip != null) Align(alignment: AlignmentDirectional.centerStart, child: tagChip),
        const SizedBox(height: AppSpacing.sm),
        const NowPlayingSeekBar(),
        const SizedBox(height: AppSpacing.sm),
        const NowPlayingControls(),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: pills,
        ),
        const SizedBox(height: AppSpacing.md),
        quickActions,
        const SizedBox(height: AppSpacing.lg),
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
                const NowPlayingSeekBar(),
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

class _Head extends ConsumerWidget {
  const _Head();

  /// Spec §4.10 item 1: the head is 56 high.
  static const double _height = 56;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final listName = ref.watch(nowPlayingSessionProvider.select((s) => s.listName));
    final shuffleKind = ref.watch(nowPlayingSessionProvider.select((s) => s.shuffleKind));
    // At least 56 high; grows at large text so "Playing from" and the list name never clip.
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _height),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: l10n.nowPlayingClose,
            icon: const Icon(AppIcons.keyboardArrowDown),
          ),
          Expanded(
            child: listName == null
                ? const SizedBox.shrink()
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        l10n.nowPlayingPlayingFrom,
                        style: textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      Text(
                        listName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(color: colors.onSurface),
                      ),
                      if (shuffleKind != ShuffleKind.off) _ShuffleLine(kind: shuffleKind),
                    ],
                  ),
          ),
          // The placeholder balances the close button so the list name stays centred.
          const NowPlayingSpeedBadge(placeholder: SizedBox(width: AppSizes.iconButton)),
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

  /// Lyrics mode: 18 / 23 beside the small cover (spec §4.10).
  final bool isCompact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final song = ref.watch(nowPlayingSongProvider(songId)).value?.song;
    final isFavourite = ref.watch(nowPlayingIsFavouriteProvider(songId)).value ?? false;
    final artist = shownArtist(song?.artist, l10n.unknownArtist);
    final titleStyle = (isCompact ? AppLyricsText.compactTitle : textTheme.headlineSmall)?.copyWith(
      color: colors.onSurface,
    );
    final artistStyle = (isCompact ? AppLyricsText.compactArtist : textTheme.bodyLarge)?.copyWith(
      color: colors.onSurfaceVariant,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Stack(
            children: [
              // In cover mode the block is always as high as a 2-line title and the artist, so
              // the controls below keep their place when a 2-line title gives way to a 1-line
              // one (review R1-A06). The spare line goes below the artist.
              if (!isCompact)
                ExcludeSemantics(
                  child: Opacity(
                    opacity: 0,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('\n', maxLines: 2, style: titleStyle),
                        Text(' ', maxLines: 1, style: artistStyle),
                      ],
                    ),
                  ),
                ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song?.title ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: artistStyle),
                ],
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () async {
            final isNowFavourite = await ref
                .read(nowPlayingActionsProvider)
                .toggleFavourite(songId);
            if (!context.mounted) return;
            showAppSnackBar(
              context,
              message: isNowFavourite
                  ? l10n.nowPlayingAddedToFavourites
                  : l10n.nowPlayingRemovedFromFavourites,
              onUndo: () => ref.read(nowPlayingActionsProvider).toggleFavourite(songId),
            );
          },
          tooltip: isFavourite ? l10n.nowPlayingRemoveFavourite : l10n.nowPlayingAddFavourite,
          icon: Icon(
            AppIcons.favorite,
            fill: isFavourite ? 1 : 0,
            color: isFavourite ? colors.primary : colors.onSurfaceVariant,
          ),
        ),
      ],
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

/// A Now playing quick action (spec §4.10 item 8): icon 22 over an 11 dp label, 60 wide.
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
  static const double _iconSize = 22;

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
        borderRadius: AppRadii.cardRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.cardRadius,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: _minWidth,
              minHeight: AppSizes.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xs),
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
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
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
