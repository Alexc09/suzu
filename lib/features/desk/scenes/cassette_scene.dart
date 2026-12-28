import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/oklch.dart';
import '../desk_metal_key.dart';
import '../desk_movement.dart';
import '../desk_parts.dart';
import '../desk_scene.dart';
import '../desk_touch.dart';
import 'cassette_reels.dart';
import 'cassette_winding.dart';

/// A cassette in its deck with the song written on its label; the tape winds from the left reel to
/// the right one as the song goes on. Measures: tonal-desk.css.
const cassetteScene = DeskScene(
  id: 'cassette',
  name: _name,
  backdrop: _backdrop,
  build: _build,
  hasOwnControls: true,
);

String _name(AppLocalizations l10n) => l10n.deskSceneCassette;

Decoration _backdrop(DeskSceneData data) => BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [oklch(0.21, 0.008, 250), oklch(0.14, 0.006, 250)],
  ),
);

Widget _build(BuildContext context, DeskSceneData data) => Stack(
  clipBehavior: Clip.none,
  children: data.isUpright
      ? [
          Positioned(left: 96, top: 92, child: _CoverCard(data: data, size: 220)),
          Positioned(
            left: 22,
            top: 352,
            child: _Deck(
              data: data,
              places: const _Places(width: 368, tapeHeight: 210, isUpright: true),
            ),
          ),
        ]
      : [
          Positioned(left: 56, top: 88, child: _CoverCard(data: data, size: 236)),
          Positioned(
            left: 330,
            top: 36,
            child: _Deck(
              data: data,
              places: const _Places(width: 545, tapeHeight: 204, isUpright: false),
            ),
          ),
        ],
);

/// The cover as the card of the cassette's box, laid down a little askew.
class _CoverCard extends StatelessWidget {
  const _CoverCard({required this.data, required this.size});

  static const double _radius = 6;
  static const double _angle = -2 * math.pi / 180;

  final DeskSceneData data;
  final double size;

  @override
  Widget build(BuildContext context) => Transform.rotate(
    angle: _angle,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_radius),
        boxShadow: [deskShadow(y: 16, blur: 34, opacity: 0.6)],
      ),
      child: DeskCover(data: data, size: size, radius: _radius),
    ),
  );
}

/// Where the parts lie in a deck of [width]; from the outside in: deck, window, tape, label.
@immutable
class _Places {
  const _Places({required this.width, required this.tapeHeight, required this.isUpright});

  static const double padding = 20;
  static const double rowHeight = 28;
  static const double _windowPadding = 12;
  static const double windowRadius = 12;
  static const double _rowGap = 16;
  static const int _keyCount = 4;
  static const double _keyHeight = 56;
  static const double _keyGap = 8;
  static const double _keysTopGap = 14;
  static const double _keyWidthSideways = 64;
  static const double _reelsSide = 14;
  static const double _reelsBottom = 6;
  static const double _reel = 92;
  static const double _bridgeWidth = 56;

  final double width;
  final double tapeHeight;

  /// The keys lie below the counter then, and beside it otherwise.
  final bool isUpright;

  Size get deck => Size(width, keys.bottom + padding);

  Rect get window => const Offset(padding, padding) & Size(width - 2 * padding, tapeHeight + 24);

  Rect get tape => window.deflate(_windowPadding);

  Rect get label => Rect.fromLTWH(tape.left + 12, tape.top + 10, tape.width - 24, 88);

  Rect get words =>
      Rect.fromLTRB(label.left + 12, label.top + 7, label.right - 34, label.bottom - 7);

  Rect get side => Rect.fromLTWH(label.right - 28, label.top + 8, 20, 20);

  double get _bottomTop => window.bottom + _rowGap;

  /// The counter and the lamp.
  Rect get row => isUpright
      ? Rect.fromLTWH(padding, _bottomTop, width - 2 * padding, rowHeight)
      : Rect.fromLTRB(
          padding,
          keys.center.dy - rowHeight / 2,
          keys.left - _rowGap,
          keys.center.dy + rowHeight / 2,
        );

  Rect get keys {
    final right = width - padding;
    return isUpright
        ? Rect.fromLTWH(padding, _bottomTop + rowHeight + _keysTopGap, right - padding, _keyHeight)
        : Rect.fromLTWH(
            right - _keyCount * (_keyWidthSideways + _keyGap) + _keyGap,
            _bottomTop,
            _keyCount * (_keyWidthSideways + _keyGap) - _keyGap,
            _keyHeight,
          );
  }

  Rect keyAt(int index) {
    final keyWidth = (keys.width + _keyGap) / _keyCount - _keyGap;
    return Rect.fromLTWH(keys.left + index * (keyWidth + _keyGap), keys.top, keyWidth, _keyHeight);
  }

  /// Both reels, as high as a full one.
  Rect get reels => Rect.fromLTRB(
    tape.left + _reelsSide,
    tape.bottom - _reelsBottom - _reel,
    tape.right - _reelsSide,
    tape.bottom - _reelsBottom,
  );

  Rect get bridge => Rect.fromCenter(center: reels.center, width: _bridgeWidth, height: 26);

  /// From the end of [reels] to the middle of the reel there: the free width goes in equal parts to
  /// both sides of the two reels and the bridge.
  double get reelInset => (reels.width - 2 * _reel - _bridgeWidth) / 6 + _reel / 2;
}

/// Only the hubs turn, and once a second the tape and the counter change: all else stays painted.
class _Deck extends StatefulWidget {
  const _Deck({required this.data, required this.places});

  final DeskSceneData data;
  final _Places places;

  @override
  State<_Deck> createState() => _DeckState();
}

class _DeckState extends State<_Deck> {
  static const _turn = Duration(milliseconds: 2600);

  /// A step moves the rim of a hub by 2 dp.
  static const _turnStepsPerSecond = 20;

  static double _shareOf(DeskSceneData data) => data.progress.value.share;

  late final _winding = CassetteWinding(
    dataOf: () => widget.data,
    onChanged: () => setState(() {}),
  );

  @override
  void dispose() {
    _winding.dispose();
    super.dispose();
  }

  void _wind(int direction) => _winding.start(direction, turnsReels: !AppMotion.isReduced(context));

  void _endWinding({required bool isCancelled}) =>
      isCancelled ? _winding.cancel() : _winding.letGo();

  @override
  Widget build(BuildContext context) {
    final _Deck(:data, :places) = widget;
    return SizedBox.fromSize(
      size: places.deck,
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(child: CustomPaint(painter: _DeckPainter(places))),
          ),
          Positioned.fromRect(
            rect: places.words,
            child: _LabelWords(data: data, width: places.words.width),
          ),
          Positioned.fromRect(rect: places.side, child: const _SideSign()),
          Positioned.fromRect(
            rect: places.reels,
            child: DeskGlide(
              data: data,
              valueOf: _shareOf,
              builder: (context, share) => RepaintBoundary(
                child: CustomPaint(
                  painter: CassetteTapePainter(share: share, reelInset: places.reelInset),
                ),
              ),
            ),
          ),
          Positioned.fromRect(
            rect: places.reels,
            child: DeskSteps(
              isMoving: data.isMoving && !_winding.isWinding,
              period: _turn,
              stepsPerSecond: _turnStepsPerSecond,
              builder: (context, share) => RepaintBoundary(
                child: CustomPaint(
                  painter: CassetteHubsPainter(
                    turn: share,
                    wound: _winding.turns,
                    reelInset: places.reelInset,
                  ),
                ),
              ),
            ),
          ),
          Positioned.fromRect(
            rect: places.window,
            child: DeskKey(
              label: null,
              onPressed: data.actions.playPause,
              builder: (_, _) => const SizedBox.expand(),
            ),
          ),
          Positioned.fromRect(
            rect: places.row,
            child: Row(
              children: [
                DeskSpokenPlace(
                  data: data,
                  cornerRadius: 3,
                  child: _Counter(progress: data.progress),
                ),
                SizedBox(width: places.isUpright ? 16 : 14),
                Expanded(
                  child: Align(
                    alignment: places.isUpright ? Alignment.centerRight : Alignment.centerLeft,
                    child: DeskKey(
                      label: null,
                      onPressed: data.actions.playPause,
                      builder: (_, isPressed) =>
                          _Lamp(isPlaying: data.isPlaying, isPressed: isPressed),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ..._buildKeys(AppLocalizations.of(context)),
        ],
      ),
    );
  }

  List<Widget> _buildKeys(AppLocalizations l10n) {
    final _Deck(:data, :places) = widget;
    final DeskSceneData(:actions, :isPlaying) = data;
    Widget key(int index, DeskKey key) =>
        Positioned.fromRect(rect: places.keyAt(index), child: key);
    DeskKey winder(IconData icon, String label, VoidCallback skip, int direction) => DeskKey(
      label: label,
      onPressed: skip,
      onHoldStart: () => _wind(direction),
      onHoldEnd: _endWinding,
      builder: (_, isPressed) => _KeyPicture(icon: icon, isDown: isPressed),
    );
    // Play and Pause only do what is written on them: pressed while down already, they do nothing.
    DeskKey latch(IconData icon, String label, Color light, {required bool isOn}) => DeskKey(
      label: label,
      isOn: isOn,
      onPressed: isOn ? () {} : actions.playPause,
      builder: (_, isPressed) =>
          _KeyPicture(icon: icon, isDown: isPressed || isOn, light: isOn ? light : null),
    );
    return [
      key(0, winder(AppIcons.fastRewind, l10n.previous, actions.previous, -1)),
      key(1, latch(AppIcons.playArrow, l10n.play, oklch(0.8, 0.14, 150), isOn: isPlaying)),
      key(2, latch(AppIcons.pause, l10n.pause, oklch(0.82, 0.13, 75), isOn: !isPlaying)),
      key(3, winder(AppIcons.fastForward, l10n.next, actions.next, 1)),
    ];
  }
}

class _KeyPicture extends StatelessWidget {
  const _KeyPicture({required this.icon, required this.isDown, this.light});

  static final _look = DeskMetalLook(
    up: (oklch(0.42, 0.005, 250), oklch(0.3, 0.005, 250)),
    down: (oklch(0.28, 0.005, 250), oklch(0.34, 0.005, 250)),
    topRadius: 7,
    bottomRadius: 10,
    lightLine: 0.18,
    edge: oklch(0.15, 0, 0),
    edgeHeight: 4,
    shadow: (y: 7, blur: 12, opacity: 0.5),
    innerShadow: (y: 2, blur: 7, opacity: 0.6),
    travel: 3,
  );

  final IconData icon;
  final bool isDown;

  /// The icon's colour while the key stays down.
  final Color? light;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: DeskMetalKey(
      look: _look,
      isDown: isDown,
      child: Icon(icon, size: 28, fill: 1, color: light ?? oklch(0.88, 0.01, 250)),
    ),
  );
}

/// Title and artist as if written by hand on the label.
class _LabelWords extends StatelessWidget {
  const _LabelWords({required this.data, required this.width});

  final DeskSceneData data;
  final double width;

  @override
  Widget build(BuildContext context) => DeskShrinkToFit(
    width: width,
    alignment: Alignment.topLeft,
    child: DeskWords(
      data: data,
      isCentered: false,
      titleColor: oklch(0.27, 0.05, 262),
      titleStyle: const TextStyle(
        fontStyle: FontStyle.italic,
        fontWeight: AppFontWeights.semiBoldPlus,
        fontSize: 17,
        height: 1.25,
      ),
      artistGap: 2,
      artistStyle: TextStyle(
        fontFamily: AppFonts.display,
        fontFamilyFallback: AppFonts.displayFallback,
        fontStyle: FontStyle.italic,
        fontSize: 14,
        color: oklch(0.38, 0.04, 262),
      ),
    ),
  );
}

/// The round "A" of the cassette's first side: part of the picture, not words to read.
class _SideSign extends StatelessWidget {
  const _SideSign();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: oklch(0.32, 0.05, 262)),
      child: Center(
        child: Text(
          'A',
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
            fontSize: 11,
            height: 1,
            leadingDistribution: TextLeadingDistribution.even,
            color: oklch(0.85, 0.03, 85),
          ),
        ),
      ),
    ),
  );
}

/// The four wheels with minutes and seconds. Repaints alone; every wheel has a fixed size.
class _Counter extends StatelessWidget {
  const _Counter({required this.progress});

  static const double _wheelGap = 2;
  static const double _minutesGap = 9;

  final ValueListenable<DeskProgress> progress;

  /// "0159". It has two wheels for the minutes and starts again after 99, as a real one does.
  static String _digitsAt(Duration position) {
    String two(int number) => number.toString().padLeft(2, '0');
    return two(position.inMinutes % 100) + two(position.inSeconds % 60);
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: ValueListenableBuilder(
        valueListenable: progress,
        builder: (context, now, _) {
          final digits = _digitsAt(now.position);
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Wheel(digits[0]),
              const SizedBox(width: _wheelGap),
              _Wheel(digits[1]),
              const SizedBox(width: _minutesGap),
              _Wheel(digits[2]),
              const SizedBox(width: _wheelGap),
              _Wheel(digits[3]),
            ],
          );
        },
      ),
    ),
  );
}

class _Wheel extends StatelessWidget {
  const _Wheel(this.digit);

  /// Larger digits would not fit on the wheel.
  static const double _largestTextScale = 1.5;

  final String digit;

  @override
  Widget build(BuildContext context) => Container(
    width: 19,
    height: _Places.rowHeight,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: oklch(0.11, 0, 0),
      borderRadius: const BorderRadius.all(Radius.circular(3)),
    ),
    child: Text(
      digit,
      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: _largestTextScale),
      style: deskMonoStyle.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 16,
        height: 1,
        color: oklch(0.84, 0.02, 80),
      ),
    ),
  );
}

/// Green "PLAY" or amber "PAUSE". Silent for a screen reader: the keys Play and Pause say what a tap
/// does, and this would say the opposite.
class _Lamp extends StatelessWidget {
  const _Lamp({required this.isPlaying, required this.isPressed});

  static const double _textSize = 12;

  final bool isPlaying;
  final bool isPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final light = isPlaying ? oklch(0.72, 0.14, 150) : oklch(0.75, 0.13, 75);
    return ExcludeSemantics(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: light,
                boxShadow: [deskGlow(blur: 8, color: light.withValues(alpha: 0.7))],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              (isPlaying ? l10n.play : l10n.pause).toUpperCase(),
              maxLines: 1,
              style: TextStyle(
                fontFamily: AppFonts.body,
                fontWeight: AppFontWeights.semiBoldPlus,
                fontSize: _textSize,
                height: 1,
                leadingDistribution: TextLeadingDistribution.even,
                letterSpacing: 0.12 * _textSize,
                color: oklch(isPressed ? 0.9 : 0.7, 0.01, 250),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The deck, the window, the cassette and its empty label: all that never moves.
class _DeckPainter extends CustomPainter {
  const _DeckPainter(this.places);

  static const double _ruleEvery = 22;

  final _Places places;

  @override
  void paint(Canvas canvas, Size size) {
    final deck = _rounded(Offset.zero & size, 22);
    paintDeskShadow(canvas, deck, y: 20, blur: 44, opacity: 0.55);
    _fill(canvas, deck, oklch(0.27, 0.005, 250), oklch(0.2, 0.005, 250));
    paintDeskLightLine(canvas, deck, opacity: 0.07);

    final window = _rounded(places.window, _Places.windowRadius);
    canvas.drawRRect(window, Paint()..color = oklch(0.09, 0, 0));
    paintDeskInnerShadow(canvas, window, y: 2, blur: 8, color: Colors.black.withValues(alpha: 0.7));
    _fill(canvas, _rounded(places.tape, 10), oklch(0.32, 0.008, 250), oklch(0.25, 0.008, 250));
    canvas.drawRRect(_rounded(places.bridge, 6), Paint()..color = oklch(0.13, 0, 0, 0.7));
    _paintLabel(canvas);
  }

  void _fill(Canvas canvas, RRect shape, Color top, Color bottom) =>
      canvas.drawRRect(shape, Paint()..shader = deskGradient(shape.outerRect, 180, [top, bottom]));

  void _paintLabel(Canvas canvas) {
    final label = places.label;
    final shape = _rounded(label, 6);
    canvas
      ..save()
      ..clipRRect(shape)
      ..drawRect(label, Paint()..color = oklch(0.74, 0.03, 85));
    final rule = Paint()..color = oklch(0.6, 0.04, 250, 0.35);
    for (var bottom = _ruleEvery; bottom <= label.height; bottom += _ruleEvery) {
      canvas.drawRect(Rect.fromLTWH(label.left, label.top + bottom - 1, label.width, 1), rule);
    }
    canvas.restore();
  }

  static RRect _rounded(Rect rect, double radius) =>
      RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  bool shouldRepaint(_DeckPainter oldDelegate) => oldDelegate.places != places;
}
