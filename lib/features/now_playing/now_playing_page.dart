import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/settings/ai_enabled.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/ai_tag_chip.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/undo_snackbar.dart';
import '../../data/playback/speed_pitch_controller.dart';
import 'more_like_this_sheet.dart';
import 'now_playing_controls.dart';
import 'now_playing_host.dart';
import 'now_playing_view_model.dart';
import 'song_info_sheet.dart';
import 'speed_pitch_badge.dart';
import 'speed_pitch_sheet.dart';
import 'song_tags_wording.dart';

/// Drag-down-to-close thresholds (spec §6.12).
abstract final class NowPlayingDrag {
  static const double closeDistance = 140;

  /// dp per second (0.55 dp/ms).
  static const double closeVelocity = 550;
}

/// Now playing, default "Big cover" style (spec §4.10). Lyrics, sound and the sleep timer come
/// in later milestones, so their buttons are left out.
class NowPlayingPage extends ConsumerStatefulWidget {
  const NowPlayingPage({super.key});

  /// A full-screen route that slides up from the bottom.
  static Route<void> route() => MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) => const NowPlayingPage(),
  );

  @override
  ConsumerState<NowPlayingPage> createState() => _NowPlayingPageState();
}

class _NowPlayingPageState extends ConsumerState<NowPlayingPage> {
  double _dragOffset = 0;

  /// Dragging down at the top of the page pulls it down; far enough or fast enough closes it.
  bool _onScroll(ScrollNotification notification) {
    if (notification is OverscrollNotification &&
        notification.overscroll < 0 &&
        notification.dragDetails != null) {
      setState(() => _dragOffset -= notification.overscroll);
    } else if (notification is ScrollEndNotification && _dragOffset > 0) {
      final velocity = notification.dragDetails?.primaryVelocity ?? 0;
      if (_dragOffset > NowPlayingDrag.closeDistance ||
          velocity > NowPlayingDrag.closeVelocity) {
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
    return Scaffold(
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
                : _NowPlayingBody(songId: songId),
          ),
        ),
      ),
    );
  }
}

class _NowPlayingBody extends ConsumerWidget {
  const _NowPlayingBody({required this.songId});

  final int songId;

  /// The cover takes at most this share of the page's height.
  static const double _coverMaxHeightShare = 0.42;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final details = ref.watch(nowPlayingSongProvider(songId)).value;
    final isAiOn = ref.watch(aiEnabledProvider);
    final tags = details?.tags;
    final host = ref.read(nowPlayingHostProvider);
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        // Always scrollable so a drag down at the top reaches the page's close gesture.
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              children: [
                const _Head(),
                const SizedBox(height: AppSpacing.sm),
                _Cover(
                  songId: songId,
                  maxHeight: constraints.maxHeight * _coverMaxHeightShare,
                ),
                const SizedBox(height: AppSpacing.xl),
                _TitleRow(songId: songId),
                if (isAiOn && tags != null)
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AiTagChip(
                      confidence: tags.chipConfidence,
                      styleNames: tags.styleNames,
                      onTap: () => showSongInfoSheet(context, songId),
                    ),
                  ),
                const SizedBox(height: AppSpacing.sm),
                const NowPlayingSeekBar(),
                const SizedBox(height: AppSpacing.sm),
                const NowPlayingControls(),
                const SizedBox(height: AppSpacing.lg),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    if (isAiOn && tags != null)
                      PillButton(
                        label: l10n.nowPlayingMoreLikeThis,
                        icon: AppIcons.autoAwesome,
                        style: PillButtonStyle.tonal,
                        onPressed: () => showMoreLikeThisSheet(context, songId),
                      ),
                    PillButton(
                      label: l10n.nowPlayingSongInfo,
                      icon: AppIcons.info,
                      style: PillButtonStyle.outline,
                      onPressed: () => showSongInfoSheet(context, songId),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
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
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
    final listName = ref.watch(
      nowPlayingSessionProvider.select((s) => s.listName),
    );
    final shuffleKind = ref.watch(
      nowPlayingSessionProvider.select((s) => s.shuffleKind),
    );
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
                        style: textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        listName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge?.copyWith(
                          color: colors.onSurface,
                        ),
                      ),
                      if (shuffleKind != ShuffleKind.off)
                        _ShuffleLine(kind: shuffleKind),
                    ],
                  ),
          ),
          // The placeholder balances the close button so the list name stays centred.
          const NowPlayingSpeedBadge(
            placeholder: SizedBox(width: AppSizes.iconButton),
          ),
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
        Icon(
          isSimilarity ? AppIcons.autoAwesome : AppIcons.shuffle,
          size: _iconSize,
          color: color,
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            isSimilarity ? l10n.shuffleSimilarityOn : l10n.shuffleOn,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _Cover extends ConsumerWidget {
  const _Cover({required this.songId, required this.maxHeight});

  final int songId;
  final double maxHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(nowPlayingSongProvider(songId)).value;
    final appColors = context.appColors;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth < maxHeight
            ? constraints.maxWidth
            : maxHeight;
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
  const _TitleRow({required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final song = ref.watch(nowPlayingSongProvider(songId)).value?.song;
    final isFavourite =
        ref.watch(nowPlayingIsFavouriteProvider(songId)).value ?? false;
    final artist = song == null || song.artist.trim().isEmpty
        ? l10n.unknownArtist
        : song.artist;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                song?.title ?? '',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineSmall?.copyWith(
                  color: colors.onSurface,
                ),
              ),
              Text(
                artist,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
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
              onUndo: () =>
                  ref.read(nowPlayingActionsProvider).toggleFavourite(songId),
            );
          },
          tooltip: isFavourite
              ? l10n.nowPlayingRemoveFavourite
              : l10n.nowPlayingAddFavourite,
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: semanticLabel ?? label,
      excludeSemantics: true,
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
                  color: isHighlighted ? colors.primary : colors.onSurface,
                ),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isHighlighted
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
    );
  }
}
