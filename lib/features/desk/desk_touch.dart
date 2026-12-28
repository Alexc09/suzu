import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../core/format/duration_format.dart';
import '../../core/glass/slider_as_one_part.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/min_touch_target.dart';
import 'desk_scene.dart';
import 'desk_track.dart';

/// A part of a scene that is pressed, such as a key of the cassette deck. As large as its picture,
/// but it takes touches on at least 48 x 48 of the canvas.
///
/// A swipe that starts here still changes the scene.
class DeskKey extends StatefulWidget {
  const DeskKey({super.key, required this.label, required this.onPressed, required this.builder});

  /// For the screen reader. Null when a button of the page does the same: the part is silent then,
  /// or it would be read twice.
  final String? label;

  final VoidCallback onPressed;

  /// The picture, up or pressed.
  final Widget Function(BuildContext context, bool isPressed) builder;

  /// So long a quick tap is seen.
  static const shortestPress = Duration(milliseconds: 90);

  @override
  State<DeskKey> createState() => _DeskKeyState();
}

class _DeskKeyState extends State<DeskKey> {
  bool _isPressed = false;
  Timer? _shortestPress;

  /// The finger that presses, and where it came down on the screen; null once it left.
  (int, Offset)? _finger;

  void _pressDown(PointerDownEvent finger) {
    if (_finger != null) return;
    _finger = (finger.pointer, finger.position);
    _shortestPress?.cancel();
    _shortestPress = Timer(DeskKey.shortestPress, _showUpWhenLeft);
    setState(() => _isPressed = true);
  }

  /// From here on it is no tap any more.
  void _followFinger(PointerMoveEvent finger) {
    if (_finger case (
      final pointer,
      final start,
    ) when pointer == finger.pointer && (finger.position - start).distance > kTouchSlop) {
      _release(finger);
    }
  }

  void _release(PointerEvent finger) {
    if (_finger?.$1 != finger.pointer) return;
    _finger = null;
    _showUpWhenLeft();
  }

  void _showUpWhenLeft() {
    if (_finger != null || (_shortestPress?.isActive ?? false)) return;
    setState(() => _isPressed = false);
  }

  void _run() {
    HapticFeedback.selectionClick();
    widget.onPressed();
  }

  @override
  void dispose() {
    _shortestPress?.cancel();
    // The finger still tells this part when it leaves.
    _finger = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label;
    return ExcludeSemantics(
      excluding: label == null,
      child: MinTouchTarget(
        child: Semantics(
          button: true,
          label: label,
          onTap: _run,
          excludeSemantics: true,
          child: Listener(
            onPointerDown: _pressDown,
            onPointerMove: _followFinger,
            onPointerUp: _release,
            onPointerCancel: _release,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _run,
              child: widget.builder(context, _isPressed),
            ),
          ),
        ),
      ),
    );
  }
}

/// A part of a scene by which one moves through the song, such as a line or a record player's arm.
/// As large as [child], but it takes touches on at least 48 x 48 of the canvas.
///
/// A drag that starts here never changes the scene.
class DeskDragArea extends StatefulWidget {
  const DeskDragArea({
    super.key,
    required this.data,
    this.track = const DeskLineTrack(),
    this.isGrabbed = false,
    required this.isSpoken,
    required this.child,
  });

  final DeskSceneData data;
  final DeskTrack track;

  /// False: the song goes to where the finger is, also for a tap, as on a line. True: the part moves
  /// as far as the finger does, from where it is, and a tap does nothing, as with an arm. The area
  /// may then lie inside what turns or moves with the song.
  final bool isGrabbed;

  /// The screen reader gets a slider "Position in song". Only one part of a scene may have it, and
  /// the time in words is then left out for it.
  final bool isSpoken;

  final Widget child;

  @override
  State<DeskDragArea> createState() => _DeskDragAreaState();
}

class _DeskDragAreaState extends State<DeskDragArea> {
  /// A drag starts at twice this. Less than anywhere else on the page, so that it wins over the swipe
  /// to another scene, and the part comes along at once.
  static const _slop = DeviceGestureSettings(touchSlop: 4);

  bool _isDragging = false;

  /// Added to the finger's place, for a part that is grabbed.
  double _grabOffset = 0;

  double _shareAt(Offset place) => widget.track.shareAt(place, context.size!);

  void _begin(DragStartDetails drag) {
    final share = _shareAt(drag.localPosition);
    _isDragging = true;
    _grabOffset = widget.isGrabbed ? widget.data.progress.value.share - share : 0;
    widget.data.actions.beginDrag((share + _grabOffset).clamp(0.0, 1.0));
  }

  void _move(DragUpdateDetails drag) {
    if (!_isDragging) return;
    final share = _shareAt(drag.localPosition) + _grabOffset;
    widget.data.actions.moveDrag(share.clamp(0.0, 1.0));
  }

  void _end(DragEndDetails drag) {
    if (!_isDragging) return;
    _isDragging = false;
    widget.data.actions.endDrag();
  }

  /// The phone took the finger away, such as for its own gesture. The drag would end as if the finger
  /// had been lifted here.
  void _cancel(PointerCancelEvent finger) {
    if (!_isDragging) return;
    _isDragging = false;
    widget.data.actions.cancelDrag();
  }

  void _tap(TapUpDetails tap) {
    if (!widget.isGrabbed) widget.data.actions.jumpTo(_shareAt(tap.localPosition).clamp(0.0, 1.0));
  }

  @override
  void dispose() {
    // Another scene came or the phone was turned. Later: nothing may rebuild right now.
    if (_isDragging) scheduleMicrotask(widget.data.actions.cancelDrag);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final touch = Listener(
      onPointerCancel: _cancel,
      child: RawGestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        gestures: {
          TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
            TapGestureRecognizer.new,
            (tap) => tap.onTapUp = _tap,
          ),
          PanGestureRecognizer: GestureRecognizerFactoryWithHandlers<PanGestureRecognizer>(
            PanGestureRecognizer.new,
            (pan) => pan
              ..gestureSettings = _slop
              ..dragStartBehavior = DragStartBehavior.down
              ..onStart = _begin
              ..onUpdate = _move
              ..onEnd = _end,
          ),
        },
        child: ExcludeSemantics(child: widget.child),
      ),
    );
    return ExcludeSemantics(
      excluding: !widget.isSpoken,
      child: MinTouchTarget(
        child: _SpokenPlace(
          data: widget.data,
          l10n: AppLocalizations.of(context),
          step: sliderStepShare(Theme.of(context).platform),
          textDirection: Directionality.of(context),
          child: touch,
        ),
      ),
    );
  }
}

/// The slider for the screen reader. It follows the song without a rebuild, which would lay out the
/// whole stage each second.
class _SpokenPlace extends SingleChildRenderObjectWidget {
  const _SpokenPlace({
    required this.data,
    required this.l10n,
    required this.step,
    required this.textDirection,
    required super.child,
  });

  final DeskSceneData data;
  final AppLocalizations l10n;
  final double step;
  final TextDirection textDirection;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSpokenPlace(this);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderSpokenPlace).part = this;
}

class _RenderSpokenPlace extends RenderProxyBox {
  _RenderSpokenPlace(this._part);

  _SpokenPlace _part;
  set part(_SpokenPlace part) {
    if (attached) _part.data.progress.removeListener(markNeedsSemanticsUpdate);
    _part = part;
    if (attached) _part.data.progress.addListener(markNeedsSemanticsUpdate);
    markNeedsSemanticsUpdate();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _part.data.progress.addListener(markNeedsSemanticsUpdate);
  }

  @override
  void detach() {
    _part.data.progress.removeListener(markNeedsSemanticsUpdate);
    super.detach();
  }

  void _moveBy(double step) {
    final data = _part.data;
    data.actions.jumpTo((data.progress.value.share + step).clamp(0.0, 1.0));
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    final now = _part.data.progress.value;
    final hasLength = now.length > Duration.zero;
    final step = _part.step;
    String placeAt(double share) => _part.l10n.nowPlayingSeekValue(
      formatSongDuration(now.length * share.clamp(0.0, 1.0)),
      formatSongDuration(now.length),
    );
    config
      ..textDirection = _part.textDirection
      ..isSlider = true
      ..isEnabled = hasLength
      ..label = _part.l10n.nowPlayingSeek
      ..value = hasLength ? placeAt(now.share) : formatSongDuration(now.position);
    if (!hasLength) return;
    config
      ..increasedValue = placeAt(now.share + step)
      ..decreasedValue = placeAt(now.share - step)
      ..onIncrease = (() => _moveBy(step))
      ..onDecrease = (() => _moveBy(-step));
  }
}
