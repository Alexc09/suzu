import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../core/glass/glass.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/song_cover.dart';

/// Behind Now playing (design `.np-blur`, `.np-bg`): the song's cover, very soft, behind 68% page
/// colour, so the glass has something to bend. Where there is no glass, or with [art] null, a plain
/// fade into the page colour. [art] is null when nothing plays or the colours don't follow the song.
class NowPlayingBackground extends StatefulWidget {
  const NowPlayingBackground({super.key, required this.art});

  final CoverArt? art;

  @override
  State<NowPlayingBackground> createState() => _NowPlayingBackgroundState();
}

class _NowPlayingBackgroundState extends State<NowPlayingBackground> {
  /// The cover is blurred over 40 dp, so a small copy looks the same.
  static const int _decodeWidth = 96;

  /// `.np-bg`: the fade reaches the page colour at 72% of the height, 60% in AMOLED black.
  static const double _fadeEnd = 0.72;
  static const double _amoledFadeEnd = 0.6;

  final _SoftCoverCache _cache = _SoftCoverCache();
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(
    _onImage,
    onError: (_, _) => _show(null),
  );

  /// The decoded cover; null shows the default cover.
  ui.Image? _cover;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stream == null) _load();
  }

  @override
  void didUpdateWidget(NowPlayingBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.art?.artworkBytes, widget.art?.artworkBytes)) _load();
  }

  /// The last cover stays until the next one is decoded.
  void _load() {
    _stream?.removeListener(_listener);
    _stream = null;
    final bytes = widget.art?.artworkBytes;
    if (bytes == null) {
      _cover?.dispose();
      _cover = null;
      return;
    }
    _stream = ResizeImage(
      MemoryImage(bytes),
      width: _decodeWidth,
    ).resolve(createLocalImageConfiguration(context))..addListener(_listener);
  }

  void _onImage(ImageInfo info, bool _) {
    _show(info.image.clone());
    info.dispose();
  }

  void _show(ui.Image? cover) => setState(() {
    _cover?.dispose();
    _cover = cover;
  });

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _cover?.dispose();
    _cache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final art = widget.art;
    if (art == null || GlassHost.programsOf(context) == null) {
      final isAmoled = colors.surface == const Color(0xFF000000);
      // Pastel cards keep the theme's colour, so the fade takes the cover's from the highlights.
      final isCoverFade = art != null && context.appColors.isPastel;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              isCoverFade ? colors.secondaryContainer : colors.surfaceContainerHigh,
              colors.surface,
            ],
            stops: [0, isAmoled ? _amoledFadeEnd : _fadeEnd],
          ),
        ),
      );
    }
    return RepaintBoundary(
      child: CustomPaint(
        painter: _SoftCoverPainter(
          SoftCover(
            cover: _cover,
            seedKey: art.seedKey,
            brightness: Theme.of(context).brightness,
            pageColor: colors.surface,
          ),
          _cache,
        ),
      ),
    );
  }
}

/// What the soft cover is made from.
@immutable
class SoftCover {
  const SoftCover({
    required this.cover,
    required this.seedKey,
    required this.brightness,
    required this.pageColor,
  });

  /// Null is the default cover of [seedKey], without its letter.
  final ui.Image? cover;
  final String seedKey;
  final Brightness brightness;
  final Color pageColor;

  /// CSS `blur(40px)`, a Gaussian sigma.
  static const double _blurSigma = 40;
  static const double _pageColorShare = 0.68;

  /// The cover reaches this share of the screen past each edge (`inset: -20%`), so the blur's own
  /// edge is never seen.
  static const double _overscan = 0.2;

  /// Pixels per dp of the picture: at this blur a bigger one looks the same.
  static const double _pixelsPerDp = 1 / 8;

  /// The part of [draw]'s picture that is the screen.
  static Rect screenPartOf(ui.Image picture) {
    final size = Size(picture.width.toDouble(), picture.height.toDouble());
    const share = _overscan / (1 + 2 * _overscan);
    return Rect.fromLTRB(
      size.width * share,
      size.height * share,
      size.width * (1 - share),
      size.height * (1 - share),
    );
  }

  /// Draws the cover for a screen of [screen] dp, once, so that showing it costs nothing.
  ui.Image draw(Size screen) {
    const scale = (1 + 2 * _overscan) * _pixelsPerDp;
    final width = math.max(1, (screen.width * scale).round());
    final height = math.max(1, (screen.height * scale).round());
    final box = Offset.zero & Size(width.toDouble(), height.toDouble());
    final tone = GlassTone.of(brightness);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..saveLayer(
        box,
        Paint()
          ..imageFilter = ui.ImageFilter.compose(
            outer: _contrastAndBrightness(tone),
            inner: ui.ImageFilter.compose(
              outer: _saturation(tone),
              inner: ui.ImageFilter.blur(
                sigmaX: _blurSigma * _pixelsPerDp,
                sigmaY: _blurSigma * _pixelsPerDp,
                tileMode: TileMode.clamp,
              ),
            ),
          ),
      );
    if (cover case final cover?) {
      paintImage(
        canvas: canvas,
        rect: box,
        image: cover,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      );
    } else {
      _paintDefaultCover(canvas, box);
    }
    canvas
      ..restore()
      ..drawRect(box, Paint()..color = pageColor.withValues(alpha: _pageColorShare));
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    return image;
  }

  void _paintDefaultCover(Canvas canvas, Rect box) {
    final colors = DefaultCoverColors(seedKey, brightness);
    canvas.drawRect(box, Paint()..shader = colors.backgroundGradient.createShader(box));
    final disc = Rect.fromLTRB(
      box.width * DefaultCover.discInset,
      box.height * DefaultCover.discInset,
      box.width * (1 - DefaultCover.discInset),
      box.height * (1 - DefaultCover.discInset),
    );
    // CSS: a circle that reaches the corner furthest from its centre.
    final gradient = colors.discGradient();
    final centre = (gradient.center as Alignment).withinRect(disc);
    final radius = (disc.bottomRight - centre).distance / disc.shortestSide;
    canvas.drawOval(disc, Paint()..shader = colors.discGradient(radius: radius).createShader(disc));
  }

  /// CSS `saturate()`.
  static ColorFilter _saturation(GlassTone tone) {
    final s = tone.saturation;
    return ColorFilter.matrix([
      0.213 + 0.787 * s, 0.715 - 0.715 * s, 0.072 - 0.072 * s, 0, 0, //
      0.213 - 0.213 * s, 0.715 + 0.285 * s, 0.072 - 0.072 * s, 0, 0, //
      0.213 - 0.213 * s, 0.715 - 0.715 * s, 0.072 + 0.928 * s, 0, 0, //
      0, 0, 0, 1, 0,
    ]);
  }

  /// CSS `contrast()`, then `brightness()`.
  static ColorFilter _contrastAndBrightness(GlassTone tone) {
    final scale = tone.contrast * tone.brightness;
    final shift = (1 - tone.contrast) / 2 * tone.brightness * 255;
    return ColorFilter.matrix([
      scale, 0, 0, 0, shift, //
      0, scale, 0, 0, shift, //
      0, 0, scale, 0, shift, //
      0, 0, 0, 1, 0,
    ]);
  }

  @override
  bool operator ==(Object other) =>
      other is SoftCover &&
      other.cover == cover &&
      other.seedKey == seedKey &&
      other.brightness == brightness &&
      other.pageColor == pageColor;

  @override
  int get hashCode => Object.hash(cover, seedKey, brightness, pageColor);
}

/// Keeps the last drawn picture until the cover, the colours or the screen change.
class _SoftCoverCache {
  (SoftCover, Size)? _key;
  ui.Image? _picture;

  ui.Image pictureFor(SoftCover cover, Size screen) {
    final key = (cover, screen);
    if (_key != key) {
      _picture?.dispose();
      _picture = cover.draw(screen);
      _key = key;
    }
    return _picture!;
  }

  void dispose() => _picture?.dispose();
}

class _SoftCoverPainter extends CustomPainter {
  _SoftCoverPainter(this.cover, this.cache);

  final SoftCover cover;
  final _SoftCoverCache cache;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final picture = cache.pictureFor(cover, size);
    canvas.drawImageRect(
      picture,
      SoftCover.screenPartOf(picture),
      Offset.zero & size,
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  @override
  bool shouldRepaint(_SoftCoverPainter oldDelegate) => oldDelegate.cover != cover;
}
