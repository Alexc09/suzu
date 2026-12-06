import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../format/artist_name.dart';
import '../l10n/app_localizations.dart';
import '../speed_pitch/speed_badge.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'pressable.dart';
import 'song_cover.dart';

/// What the mini player shows. A plain value: the now-playing feature builds it from the player.
@immutable
class MiniPlayerViewState {
  const MiniPlayerViewState({
    required this.songKey,
    required this.title,
    required this.artist,
    required this.isPlaying,
    required this.progress,
    this.artworkBytes,
  });

  /// Stable per song (its id); picks the default cover's colour.
  final String songKey;
  final String title;

  /// Null or empty shows "Unknown artist".
  final String? artist;

  /// Embedded or album art, or null for the default cover (spec §6.20).
  final Uint8List? artworkBytes;
  final bool isPlaying;

  /// How far through the song, 0–1.
  final double progress;

  @override
  bool operator ==(Object other) =>
      other is MiniPlayerViewState &&
      other.songKey == songKey &&
      other.title == title &&
      other.artist == artist &&
      identical(other.artworkBytes, artworkBytes) &&
      other.isPlaying == isPlaying &&
      other.progress == progress;

  @override
  int get hashCode => Object.hash(songKey, title, artist, artworkBytes, isPlaying, progress);
}

/// The mini player above the bottom navigation (spec §2): cover 44, title, artist, play/pause,
/// and a 2 dp progress line. Tap opens Now playing; a sideways swipe skips (spec §6.12).
class MiniPlayer extends StatefulWidget {
  const MiniPlayer({
    super.key,
    required this.state,
    required this.onOpen,
    required this.onPlayPause,
    required this.onSkipNext,
    required this.onSkipPrevious,
    this.speedBadge,
    this.onSpeedBadgeTap,
  });

  final MiniPlayerViewState state;
  final VoidCallback onOpen;
  final VoidCallback onPlayPause;
  final VoidCallback onSkipNext;
  final VoidCallback onSkipPrevious;

  /// The changed speed and pitch ("1.25× · +2 st"), shown before the artist; null hides it.
  final String? speedBadge;

  /// Opens Speed and pitch (spec §2 "Speed badge").
  final VoidCallback? onSpeedBadgeTap;

  @override
  State<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<MiniPlayer> {
  double _dragOffset = 0;
  bool _isDragging = false;

  static const double _progressInset = 14;
  static const double _progressHeight = 2;
  static const double _playIconSize = 30;

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffset += details.primaryDelta ?? 0;
      _isDragging = _dragOffset.abs() > AppGestures.miniPlayerSwipeStart;
    });
  }

  void _onDragEnd(DragEndDetails details, double width) {
    final velocity = details.primaryVelocity ?? 0;
    final isFarEnough = _dragOffset.abs() > width * AppGestures.miniPlayerSkipFraction;
    final isFlick = velocity.abs() > AppGestures.miniPlayerSkipVelocity;
    if (_isDragging && (isFarEnough || isFlick)) {
      final direction = isFarEnough ? _dragOffset : velocity;
      final isLeftSwipe = direction < 0;
      final isRtl = Directionality.of(context) == TextDirection.rtl;
      // Swipe left = next, right = previous (mirrored in right-to-left layouts).
      if (isLeftSwipe != isRtl) {
        widget.onSkipNext();
      } else {
        widget.onSkipPrevious();
      }
    }
    setState(() {
      _dragOffset = 0;
      _isDragging = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final appColors = context.appColors;
    final text = context.appText;
    final state = widget.state;
    final artist = shownArtist(state.artist, l10n.unknownArtist);
    final isReduced = AppMotion.isReduced(context);

    return LayoutBuilder(
      builder: (context, constraints) => Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: l10n.next): widget.onSkipNext,
          CustomSemanticsAction(label: l10n.previous): widget.onSkipPrevious,
        },
        child: GestureDetector(
          onHorizontalDragUpdate: _onDragUpdate,
          onHorizontalDragEnd: (details) => _onDragEnd(details, constraints.maxWidth),
          onHorizontalDragCancel: () => setState(() => _dragOffset = 0),
          child: AnimatedSlide(
            offset: Offset(_dragOffset / constraints.maxWidth, 0),
            duration: _isDragging || isReduced ? Duration.zero : AppMotion.standard.settleDuration,
            curve: AppMotion.standard.curve,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSizes.miniPlayerHeight),
              decoration: BoxDecoration(
                color: appColors.miniPlayerBackground,
                borderRadius: AppRadii.cardRadius,
                boxShadow: appColors.shadows,
              ),
              child: ClipRRect(
                borderRadius: AppRadii.cardRadius,
                child: Stack(
                  children: [
                    Pressable(
                      onTap: widget.onOpen,
                      pressedScale: AppMotion.miniPlayerPressScale,
                      borderRadius: AppRadii.cardRadius,
                      semanticLabel: l10n.miniPlayerOpen,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(8, 10, 4, 10),
                        child: Row(
                          children: [
                            SongCover(
                              art: CoverArt(
                                seedKey: state.songKey,
                                title: state.title,
                                artworkBytes: state.artworkBytes,
                              ),
                              size: AppSizes.smallCover,
                              radius: AppRadii.smallCover,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    state.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.miniPlayerTitle.copyWith(color: colors.onSurface),
                                  ),
                                  _ArtistLine(
                                    artist: artist,
                                    style: text.miniPlayerArtist.copyWith(
                                      color: colors.onSurfaceVariant,
                                    ),
                                    speedBadge: widget.speedBadge,
                                    onSpeedBadgeTap: widget.onSpeedBadgeTap,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSizes.iconButton + 4),
                          ],
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      end: 4,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: IconButton(
                          onPressed: widget.onPlayPause,
                          tooltip: state.isPlaying ? l10n.pause : l10n.play,
                          icon: Icon(
                            state.isPlaying ? AppIcons.pause : AppIcons.playArrow,
                            size: _playIconSize,
                            fill: 1,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ),
                    PositionedDirectional(
                      start: _progressInset,
                      end: _progressInset,
                      bottom: 0,
                      height: _progressHeight,
                      child: _ProgressLine(progress: state.progress),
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

/// The artist, after the small speed badge when speed or pitch is not normal.
class _ArtistLine extends StatelessWidget {
  const _ArtistLine({
    required this.artist,
    required this.style,
    required this.speedBadge,
    required this.onSpeedBadgeTap,
  });

  final String artist;
  final TextStyle style;
  final String? speedBadge;
  final VoidCallback? onSpeedBadgeTap;

  @override
  Widget build(BuildContext context) {
    final artistText = Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    final badge = speedBadge;
    final onTap = onSpeedBadgeTap;
    if (badge == null || onTap == null) return artistText;
    return Row(
      children: [
        SpeedBadge(text: badge, onTap: onTap, size: SpeedBadgeSize.small),
        // Design `.sp-badge.sm { margin-right: 6px }`.
        const SizedBox(width: 6),
        Flexible(child: artistText),
      ],
    );
  }
}

class _ProgressLine extends StatelessWidget {
  const _ProgressLine({required this.progress});

  final double progress;

  static const double _trackOpacity = 0.6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(2),
        child: ColoredBox(
          color: colors.outlineVariant.withValues(alpha: _trackOpacity),
          child: FractionallySizedBox(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: progress.clamp(0.0, 1.0),
            child: ColoredBox(color: colors.primary),
          ),
        ),
      ),
    );
  }
}
