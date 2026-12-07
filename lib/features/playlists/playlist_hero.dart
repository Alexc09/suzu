import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/shuffle/shuffle_choice.dart';
import '../../core/shuffle/list_source.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/dark_theme_of.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/pressable.dart';
import '../../core/widgets/soft_buttons.dart';
import '../../core/widgets/song_cover.dart';
import '../../core/widgets/tab_page_scaffold.dart';
import '../../data/queries/library_song.dart';
import '../../platform/artwork_cache.dart';

abstract final class _HeroSizes {
  /// Design tonal-plhead.css `.plh-hero`.
  static const double height = 348;
  static const double bottomMargin = 36;

  /// On a short screen (landscape) the picture leaves room for the buttons on its edge.
  static const double maxScreenShare = 0.75;

  static const double wordsBottom = 42;
  static const double nameSize = 32;
  static const double nameLine = 37;
  static const double countGap = 4;
  static const double countSize = 14;
  static const double countLine = 20;
  static const double countTextShare = 0.88;

  static const double playSize = 64;
  static const double playRadius = 22;
  static const double playIcon = 34;
  static const double shuffleSize = 48;
  static const double buttonGap = 12;
  static const double emptyIcon = 84;
  static const double emptyIconTop = 110;
}

/// The top of a playlist's page (design "Backdrop"): its covers behind the clock and the top bar,
/// its name on them, and Shuffle and Play on their lower edge. [onPlay] null: no buttons.
TabPageHero playlistHero(
  BuildContext context, {
  required String name,
  required String count,
  required List<LibrarySong> songs,
  required IconData emptyIcon,
  required VoidCallback? onPlay,
  VoidCallback? onShuffle,
  VoidCallback? onShuffleOptions,
}) {
  final height = math.min(
    _HeroSizes.height,
    MediaQuery.sizeOf(context).height * _HeroSizes.maxScreenShare,
  );
  final countHeight = MediaQuery.textScalerOf(context).scale(_HeroSizes.countLine);
  return TabPageHero(
    height: height,
    titleBottom: height - _HeroSizes.wordsBottom - countHeight - _HeroSizes.countGap,
    child: SizedBox(
      height: height + _HeroSizes.bottomMargin,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: height,
            child: Theme(
              data: darkThemeOf(context),
              child: _Picture(
                name: name,
                nameMaxLines: height < _HeroSizes.height ? 1 : 2,
                count: count,
                songs: songs,
                emptyIcon: emptyIcon,
              ),
            ),
          ),
          if (onPlay != null)
            PositionedDirectional(
              end: AppSpacing.listSide,
              top: height - _HeroSizes.playSize / 2,
              child: _EdgeButtons(
                onPlay: onPlay,
                onShuffle: onShuffle,
                onShuffleOptions: onShuffleOptions,
              ),
            ),
        ],
      ),
    ),
  );
}

/// The Shuffle button's action (a plain Shuffle, or the Shuffle sheet [withOptions]); null while
/// [shuffleSongs] is not wired or there is nothing to shuffle.
VoidCallback? shuffleAction(
  BuildContext context,
  ShuffleSongsCallback? shuffleSongs,
  List<int> songIds, {
  required String listName,
  required ListSource source,
  bool withOptions = false,
}) => shuffleSongs == null || songIds.isEmpty
    ? null
    : () => shuffleSongs(
        context,
        songIds,
        listName: listName,
        withOptions: withOptions,
        source: source,
      );

class _Picture extends StatelessWidget {
  const _Picture({
    required this.name,
    required this.nameMaxLines,
    required this.count,
    required this.songs,
    required this.emptyIcon,
  });

  final String name;
  final int nameMaxLines;
  final String count;
  final List<LibrarySong> songs;
  final IconData emptyIcon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          child: songs.isEmpty
              ? ColoredBox(
                  color: colors.secondaryContainer,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: _HeroSizes.emptyIconTop),
                      child: Icon(
                        emptyIcon,
                        size: _HeroSizes.emptyIcon,
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                )
              : _Covers(songs: songs),
        ),
        const _Shade(),
        PositionedDirectional(
          start: AppSpacing.textSide,
          end: AppSpacing.textSide,
          bottom: _HeroSizes.wordsBottom,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  name,
                  maxLines: nameMaxLines,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.headlineLarge!.copyWith(
                    fontSize: _HeroSizes.nameSize,
                    height: _HeroSizes.nameLine / _HeroSizes.nameSize,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.01 * _HeroSizes.nameSize,
                    color: colors.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: _HeroSizes.countGap),
              Text(
                count,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium!.copyWith(
                  fontSize: _HeroSizes.countSize,
                  height: _HeroSizes.countLine / _HeroSizes.countSize,
                  color: Color.lerp(
                    colors.onSurfaceVariant,
                    colors.onSurface,
                    _HeroSizes.countTextShare,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Dark at the top (clock, buttons) and at the bottom (name), so light words stay readable on a
/// white cover too.
class _Shade extends StatelessWidget {
  const _Shade();

  static const double _lightness = 0.13;
  static const double _chroma = 0.015;

  @override
  Widget build(BuildContext context) {
    final hue = oklchChromaAndHue(context.colors.primary).hue;
    Color shade(double opacity) => oklch(_lightness, _chroma, hue, opacity);
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        // Design `.plh-pic::after`. Each stop is at least the one before, as in CSS.
        final stops = <double>[0];
        for (final y in [84.0, 150.0, 0.45 * height, height - 118, height]) {
          stops.add(math.max(stops.last, math.min(1, y / height)));
        }
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: stops,
              colors: [
                for (final opacity in const [.72, .58, .08, .12, .7, .86]) shade(opacity),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Four different covers, or one when there are fewer than four songs. Letter tiles fill up when
/// too few songs have a picture.
class _Covers extends ConsumerStatefulWidget {
  const _Covers({required this.songs});

  final List<LibrarySong> songs;

  @override
  ConsumerState<_Covers> createState() => _CoversState();
}

class _CoversState extends ConsumerState<_Covers> {
  static const int _tileCount = 4;

  /// Songs whose picture is looked at, so a long playlist of one album costs a few covers.
  static const int _candidateCount = 24;
  static const int _artworkPx = 640;

  /// Stays while other covers load, so the picture never goes blank.
  List<CoverArt>? _shown;

  @override
  Widget build(BuildContext context) {
    final shown = _shown = _pick() ?? _shown;
    if (shown == null) return ColoredBox(color: context.colors.surfaceContainerHigh);
    if (shown.length < _tileCount) return _tile(shown.first);
    Widget row(int first) => Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [for (final art in shown.skip(first).take(2)) Expanded(child: _tile(art))],
      ),
    );
    return Column(children: [row(0), row(2)]);
  }

  /// Null while a picture it needs still loads.
  List<CoverArt>? _pick() {
    final pictures = <CoverArt>[];
    final letters = <CoverArt>[];
    final seenIds = <int>{};
    for (final song in widget.songs.take(_candidateCount)) {
      if (!seenIds.add(song.id)) continue;
      final artwork = ref.watch(
        artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: _artworkPx)),
      );
      if (artwork.isLoading && !artwork.hasValue) return null;
      final Uint8List? bytes = artwork.value;
      final art = CoverArt(seedKey: '${song.id}', title: song.title, artworkBytes: bytes);
      if (bytes == null) {
        letters.add(art);
      } else if (!pictures.any((p) => listEquals(p.artworkBytes, bytes))) {
        // Songs of one album carry copies of the same picture.
        pictures.add(art);
        if (pictures.length == _tileCount) break;
      }
    }
    final all = [...pictures, ...letters];
    return all.take(all.length >= _tileCount ? _tileCount : 1).toList();
  }

  Widget _tile(CoverArt art) {
    final letter = DefaultCover(art: art);
    final bytes = art.artworkBytes;
    if (bytes == null) return letter;
    return Image.memory(
      bytes,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => letter,
    );
  }
}

class _EdgeButtons extends StatelessWidget {
  const _EdgeButtons({required this.onPlay, this.onShuffle, this.onShuffleOptions});

  final VoidCallback onPlay;
  final VoidCallback? onShuffle;
  final VoidCallback? onShuffleOptions;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return Row(
      children: [
        if (onShuffle != null) ...[
          _button(
            context,
            label: l10n.shuffleTitle,
            size: _HeroSizes.shuffleSize,
            radius: SoftButtonSizes.radius,
            color: colors.secondaryContainer,
            icon: Icon(
              AppIcons.shuffle,
              size: SoftButtonSizes.icon,
              color: colors.onSecondaryContainer,
            ),
            onTap: onShuffle!,
            onLongPress: onShuffleOptions,
            longPressHint: l10n.shuffleMoreWays,
          ),
          const SizedBox(width: _HeroSizes.buttonGap),
        ],
        _button(
          context,
          label: l10n.play,
          size: _HeroSizes.playSize,
          radius: _HeroSizes.playRadius,
          color: colors.primary,
          icon: Icon(
            AppIcons.playArrow,
            fill: 1,
            size: _HeroSizes.playIcon,
            color: colors.onPrimary,
          ),
          onTap: onPlay,
        ),
      ],
    );
  }

  Widget _button(
    BuildContext context, {
    required String label,
    required double size,
    required double radius,
    required Color color,
    required Widget icon,
    required VoidCallback onTap,
    VoidCallback? onLongPress,
    String? longPressHint,
  }) {
    final corners = BorderRadius.circular(radius);
    return MergeSemantics(
      child: Semantics(
        button: true,
        label: label,
        onLongPressHint: onLongPress == null ? null : longPressHint,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: corners,
            boxShadow: context.appColors.shadows,
          ),
          child: Pressable(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: corners,
            child: SizedBox.square(
              dimension: size,
              child: Center(child: icon),
            ),
          ),
        ),
      ),
    );
  }
}
