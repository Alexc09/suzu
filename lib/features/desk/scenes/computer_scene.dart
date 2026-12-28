import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/format/clock_time_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/oklch.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';
import '../desk_stage.dart';
import 'computer_controls.dart';
import 'computer_screen.dart';

/// A player window on the desktop of an old computer that never existed: the title runs through its
/// little screen above twelve level bars. Measures: tonal-desk.css.
const computerScene = DeskScene(
  id: 'computer',
  name: _name,
  backdrop: _backdrop,
  build: _build,
  hasOwnControls: true,
);

String _name(AppLocalizations l10n) => l10n.deskSceneComputer;

Decoration _backdrop(DeskSceneData data) => const _DottedDesktop();

Widget _build(BuildContext context, DeskSceneData data) => Stack(
  clipBehavior: Clip.none,
  children: [
    Positioned(
      left: data.isUpright ? 20 : 110,
      right: data.isUpright ? 20 : 110,
      top: data.isUpright ? 116 : 28,
      child: _PlayerWindow(data: data),
    ),
    Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: _TaskBar.height,
      child: _TaskBar(data: data),
    ),
  ],
);

/// Words in the bars and boxes of a fixed height grow only as far as they fit.
TextScaler _scalerInBars(BuildContext context) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);

class _PlayerWindow extends StatelessWidget {
  const _PlayerWindow({required this.data});

  static const double _sidewaysCover = 236;
  static const double _uprightLevels = 64;
  static const double _margin = 6;

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(boxShadow: [deskShadow(y: 18, blur: 40, opacity: 0.5)]),
    child: ComputerBevel(
      isRaised: true,
      color: computerGrey,
      padding: const EdgeInsets.all(4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TitleBar(onClose: data.actions.close),
          if (data.isUpright) ...[
            Padding(
              padding: const EdgeInsets.all(_margin),
              child: AspectRatio(aspectRatio: 1, child: _buildCover()),
            ),
            Padding(
              padding: const EdgeInsets.all(_margin),
              child: _buildScreen(levelsHeight: _uprightLevels),
            ),
            ..._buildControls(),
          ] else
            SizedBox(
              height: _sidewaysCover + 2 * _margin,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(_margin),
                    child: AspectRatio(aspectRatio: 1, child: _buildCover()),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(_margin),
                            child: _buildScreen(),
                          ),
                        ),
                        ..._buildControls(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  List<Widget> _buildControls() => [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: _margin, vertical: 4),
      child: ComputerSeekBar(data: data),
    ),
    Padding(
      padding: const EdgeInsets.fromLTRB(_margin, 2, _margin, _margin),
      child: ComputerKeys(data: data),
    ),
  ];

  Widget _buildScreen({double? levelsHeight}) => ComputerBevel(
    isRaised: false,
    color: oklch(0.13, 0.02, 150),
    padding: const EdgeInsets.all(12),
    child: ComputerScreen(data: data, levelsHeight: levelsHeight),
  );

  Widget _buildCover() => ComputerBevel(
    isRaised: false,
    padding: const EdgeInsets.all(3),
    child: LayoutBuilder(
      builder: (context, room) => DeskCover(data: data, size: room.maxWidth, radius: 0),
    ),
  );
}

class _TitleBar extends StatelessWidget {
  const _TitleBar({required this.onClose});

  static const _cross = Size(34, 30);

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    padding: const EdgeInsets.only(left: 8, right: 4),
    decoration: BoxDecoration(
      gradient: LinearGradient(colors: [oklch(0.3, 0.1, 265), oklch(0.42, 0.09, 235)]),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _BellAndName(color: oklch(0.95, 0, 0)),
        SizedBox.fromSize(
          size: _cross,
          child: ComputerKey(
            // The page has a Close button of its own.
            label: null,
            onPressed: onClose,
            movesPicture: false,
            child: Icon(AppIcons.close, size: 18, weight: 700, color: computerInk),
          ),
        ),
      ],
    ),
  );
}

/// The app's bell and name: part of the picture, not words to read.
class _BellAndName extends StatelessWidget {
  const _BellAndName({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(AppIcons.notifications, size: 18, color: color),
        const SizedBox(width: 6),
        Text(
          AppLocalizations.of(context).appTitle,
          textScaler: _scalerInBars(context),
          style: _barStyle.copyWith(color: color),
        ),
      ],
    ),
  );
}

final TextStyle _barStyle = deskMonoStyle.copyWith(
  fontWeight: FontWeight.w700,
  fontSize: 14,
  height: 1,
);

/// The bar along the lower edge with the app's button, which opens the list of scenes, and the clock.
class _TaskBar extends StatelessWidget {
  const _TaskBar({required this.data});

  static const double height = 60;
  static const double _buttonHeight = 48;
  static const double _clockHeight = 40;
  static const _boxPadding = EdgeInsets.symmetric(horizontal: 12);

  final DeskSceneData data;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _TaskBarPainter(),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            height: _buttonHeight,
            child: ComputerKey(
              // The page has a button "Choose a scene" of its own.
              label: null,
              onPressed: data.actions.openScenes,
              face: computerGrey,
              light: computerGreyLight,
              padding: _boxPadding,
              movesPicture: false,
              child: _BellAndName(color: computerInk),
            ),
          ),
          SizedBox(
            height: _clockHeight,
            child: ComputerBevel(
              isRaised: false,
              padding: _boxPadding,
              child: Center(
                widthFactor: 1,
                child: ValueListenableBuilder(
                  valueListenable: data.clock,
                  builder: (context, now, _) => Text(
                    formatClockTime(context, now),
                    maxLines: 1,
                    textScaler: _scalerInBars(context),
                    style: _barStyle.copyWith(fontWeight: FontWeight.w600, color: computerInk),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Goes on far beyond the canvas to both sides and below: in a window of another shape, such as a
/// tablet's, and while the scene drifts, the bar still reaches the edges.
class _TaskBarPainter extends CustomPainter {
  const _TaskBarPainter();

  static const double _beyond = 1000;

  @override
  void paint(Canvas canvas, Size size) {
    final bar = Rect.fromLTRB(-_beyond, 0, size.width + _beyond, size.height + _beyond);
    canvas
      ..drawRect(bar, Paint()..color = computerGrey)
      ..drawRect(
        Rect.fromLTWH(bar.left, 0, bar.width, ComputerBevel.edge),
        Paint()..color = computerGreyLight,
      );
  }

  @override
  bool shouldRepaint(_TaskBarPainter oldDelegate) => false;
}

/// The green desktop with its fine dots.
class _DottedDesktop extends Decoration {
  const _DottedDesktop();

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _DottedDesktopPainter();
}

/// Paints one tile and repeats it: thousands of single dots would cost time in every frame.
class _DottedDesktopPainter extends BoxPainter {
  static const double _dotEvery = 6;

  /// Full up to the first radius, gone at the second.
  static const double _dotRadius = 1;
  static const double _dotEnd = 1.5;

  ui.Image? _tile;
  int _tilePixels = 0;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size!;
    final screen = size.width < size.height ? DeskStage.uprightCanvas : DeskStage.sidewaysCanvas;
    final scale = math.min(size.width / screen.width, size.height / screen.height);
    final side = _dotEvery * scale;
    final tile = _tileOf((side * (configuration.devicePixelRatio ?? 1)).ceil().clamp(1, 64));
    final shrink = side / tile.width;
    canvas.drawRect(
      offset & size,
      Paint()
        ..shader = ImageShader(
          tile,
          TileMode.repeated,
          TileMode.repeated,
          Matrix4.diagonal3Values(shrink, shrink, 1).storage,
          filterQuality: FilterQuality.low,
        ),
    );
  }

  ui.Image _tileOf(int pixels) {
    if (_tile case final tile? when _tilePixels == pixels) return tile;
    _tile?.dispose();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(pixels / _dotEvery);
    const middle = Offset(_dotEvery / 2, _dotEvery / 2);
    canvas
      ..drawPaint(Paint()..color = oklch(0.29, 0.05, 195))
      ..drawCircle(
        middle,
        _dotEnd,
        Paint()
          ..shader = ui.Gradient.radial(
            middle,
            _dotEnd,
            [oklch(0.36, 0.05, 195, 0.5), oklch(0.36, 0.05, 195, 0)],
            const [_dotRadius / _dotEnd, 1],
          ),
      );
    final picture = recorder.endRecording();
    final tile = picture.toImageSync(pixels, pixels);
    picture.dispose();
    _tilePixels = pixels;
    return _tile = tile;
  }

  @override
  void dispose() {
    _tile?.dispose();
    super.dispose();
  }
}
