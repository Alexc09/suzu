import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/artist_name.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/card_text.dart';
import '../../core/theme/oklch.dart';
import '../../core/widgets/song_cover.dart';
import '../../platform/artwork_cache.dart';
import 'home_state.dart';
import 'home_view_model.dart';

/// How a card of the "Recently played" row looks at one moment. Everything else on the card keeps
/// its size and place, so moving the row needs no new layout of the words.
@immutable
class RecentCardLook {
  const RecentCardLook({
    required this.cut,
    required this.scale,
    required this.coverShift,
    required this.wordsOpacity,
  });

  /// The card is always as wide as the large one, and this much is cut off on both sides.
  final double cut;

  /// The card's width as a share of the large one: the words shrink with it.
  final double scale;

  /// The cover lags behind the card by this much.
  final double coverShift;

  final double wordsOpacity;

  /// The dark fade comes in twice as fast as the words on it, so they are readable from the start.
  double get fadeOpacity => (wordsOpacity * 2).clamp(0.0, 1.0);
}

/// One card: the song's cover with its title and artist on a dark fade.
class RecentRowCard extends ConsumerWidget {
  const RecentRowCard({
    super.key,
    required this.song,
    required this.width,
    required this.height,
    required this.look,
  });

  final HomeSong song;
  final double width;
  final double height;
  final RecentCardLook look;

  /// The cover is this much wider than the card on both sides, so it can lag behind.
  static const double _coverOverhang = 40;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artworkBytes = ref
        .watch(artworkProvider((mediaStoreId: song.mediaStoreId, sizePx: homeArtworkPx)))
        .value;
    final coverWidth = width + 2 * _coverOverhang;
    final art = CoverArt(seedKey: '${song.id}', title: song.title, artworkBytes: artworkBytes);
    final coverSide = coverWidth > height ? coverWidth : height;
    return ColoredBox(
      color: context.colors.surfaceContainerHigh,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Transform.translate(
            offset: Offset(look.coverShift, 0),
            child: OverflowBox(
              minWidth: 0,
              minHeight: 0,
              maxWidth: double.infinity,
              maxHeight: double.infinity,
              child: artworkBytes == null
                  ? SizedBox(
                      width: coverWidth,
                      height: height,
                      child: DefaultCover(art: art),
                    )
                  : SongCover(art: art, size: coverSide, radius: 0),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: _Caption(song: song, width: width, look: look),
          ),
        ],
      ),
    );
  }
}

/// White words on a dark fade (`.rc-cap`): at least 7:1, also on a white cover.
class _Caption extends StatelessWidget {
  const _Caption({required this.song, required this.width, required this.look});

  final HomeSong song;
  final double width;
  final RecentCardLook look;

  static const double _fadeHeight = 52;
  static const double _fadeMiddle = 24;
  static const double _bottomPadding = 14;
  static const double _sidePadding = 16;
  static const double _artistGap = 2;
  static const double _bottomShade = 0.84;
  static const double _textTopShade = 0.68;
  static const double _middleShade = 0.30;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hue = oklchHueOf(context.colors.primary);
    final ink = oklch(0.13, 0.02, hue);
    final words = oklch(0.985, 0.005, hue);
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _FadePainter(ink: ink, opacity: look.fadeOpacity),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: _fadeHeight, bottom: _bottomPadding),
          child: Opacity(
            opacity: look.wordsOpacity,
            child: Transform(
              // The words shrink towards the card's own lower left corner.
              transform: Matrix4.translationValues(look.cut, 0, 0)
                ..scaleByDouble(look.scale, look.scale, 1, 1),
              alignment: Alignment.bottomLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
                child: SizedBox(
                  width: width - 2 * _sidePadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        song.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: RecentRowText.title.copyWith(color: words),
                      ),
                      const SizedBox(height: _artistGap),
                      Text(
                        shownArtist(song.artist, l10n.unknownArtist),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.appText.rowSubtitle.copyWith(color: words),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 84% dark at the bottom, 68% at the top of the words, then out over [_Caption._fadeHeight].
class _FadePainter extends CustomPainter {
  const _FadePainter({required this.ink, required this.opacity});

  final Color ink;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0 || size.height <= 0) return;
    Color shade(double share) => ink.withValues(alpha: share * opacity);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            shade(0),
            shade(_Caption._middleShade),
            shade(_Caption._textTopShade),
            shade(_Caption._bottomShade),
          ],
          stops: [
            0,
            (_Caption._fadeMiddle / size.height).clamp(0.0, 1.0),
            (_Caption._fadeHeight / size.height).clamp(0.0, 1.0),
            1,
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_FadePainter oldDelegate) =>
      oldDelegate.ink != ink || oldDelegate.opacity != opacity;
}
