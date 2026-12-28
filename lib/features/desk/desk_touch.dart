import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../core/format/duration_format.dart';
import '../../core/glass/slider_as_one_part.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/widgets/min_touch_target.dart';
import 'desk_focus.dart';
import 'desk_scene.dart';
import 'desk_track.dart';

/// A part of a scene that is pressed, such as a key of the cassette deck. As large as its picture,
/// but it takes touches on at least 48 x 48 of the canvas.
///
/// A swipe that starts here still changes the scene. With a keyboard, Enter and Space press it.
class DeskKey extends StatefulWidget {
  const DeskKey({
    super.key,
    required this.label,
    this.isOn,
    required this.onPressed,
    this.onHoldStart,
    this.onHoldEnd,
    this.cornerRadius = 10,
    required this.builder,
  });

  /// For the screen reader. Null when another button does the same: the part is silent then and the
  /// keyboard passes it by, or it would be there twice.
  final String? label;

  /// For the screen reader, for a key that can stay down; null for all others.
  final bool? isOn;

  final VoidCallback onPressed;

  /// Held for [holdDelay]. From then on the finger belongs to this key: letting go does not press it
  /// and a swipe does not change the scene.
  final VoidCallback? onHoldStart;

  /// Let go, or the finger went away from the key; cancelled when the phone took the finger.
  final void Function({required bool isCancelled})? onHoldEnd;

  /// Of the picture, for the ring that the keyboard's focus draws around it.
  final double cornerRadius;

  /// The picture, up or pressed.
  final Widget Function(BuildContext context, bool isPressed) builder;

  /// So long a quick tap is seen.
  static const shortestPress = Duration(milliseconds: 90);

  static const holdDelay = Duration(milliseconds: 400);

  @override
  State<DeskKey> createState() => _DeskKeyState();
}

class _DeskKeyState extends State<DeskKey> {
  bool _isPressed = false;
  Timer? _shortestPress;

  /// The finger that presses, and where it came down on the screen; null once it left.
  (int, Offset)? _finger;

  /// [DeskKey.onHoldStart] was told, and the end not yet.
  bool _isHeld = false;

  void _pressDown(PointerDownEvent finger) {
    if (_finger != null) return;
    _finger = (finger.pointer, finger.position);
    _showPress();
  }

  void _showPress() {
    _shortestPress?.cancel();
    _shortestPress = Timer(DeskKey.shortestPress, _showUpWhenLeft);
    setState(() => _isPressed = true);
  }

  void _startHold() {
    if (_finger == null) return;
    _isHeld = true;
    HapticFeedback.selectionClick();
    widget.onHoldStart?.call();
  }

  void _endHold({required bool isCancelled}) {
    if (!_isHeld) return;
    _isHeld = false;
    widget.onHoldEnd?.call(isCancelled: isCancelled);
  }

  bool _isBeside(Offset place) {
    final key = context.findRenderObject()! as RenderBox;
    return !(Offset.zero & key.size).inflate(kTouchSlop).contains(key.globalToLocal(place));
  }

  /// From here on it is no tap any more. A held finger may tremble, as long as it stays on the key.
  void _followFinger(PointerMoveEvent finger) {
    if (_isHeld) {
      if (_finger?.$1 == finger.pointer && _isBeside(finger.position)) _release(finger);
      return;
    }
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
    _endHold(isCancelled: finger is PointerCancelEvent);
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

  static final _pressKeys = {
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.select,
  };

  KeyEventResult _onKey(KeyEvent event) {
    if (!_pressKeys.contains(event.logicalKey)) return KeyEventResult.ignored;
    if (event is KeyDownEvent) {
      _showPress();
      _run();
    }
    return KeyEventResult.handled;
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
        child: DeskFocus(
          isReachable: label != null,
          cornerRadius: widget.cornerRadius,
          onKey: _onKey,
          child: Semantics(
            button: true,
            enabled: true,
            toggled: widget.isOn,
            label: label,
            onTap: _run,
            excludeSemantics: true,
            child: Listener(
              onPointerDown: _pressDown,
              onPointerMove: _followFinger,
              onPointerUp: _release,
              onPointerCancel: _release,
              child: RawGestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                gestures: _gestures,
                child: widget.builder(context, _isPressed),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Map<Type, GestureRecognizerFactory> get _gestures => {
    TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
      TapGestureRecognizer.new,
      (tap) => tap.onTap = _run,
    ),
    if (widget.onHoldStart != null)
      LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
        () => LongPressGestureRecognizer(duration: DeskKey.holdDelay),
        (hold) => hold.onLongPress = _startHold,
      ),
  };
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
    this.onTap,
    this.onTouched,
    this.cornerRadius = 10,
    required this.child,
  });

  final DeskSceneData data;
  final DeskTrack track;

  /// False: the song goes to where the finger is, also for a tap, as on a line. True: the part moves
  /// as far as the finger does, from where it is, and a tap only does [onTap], as with an arm. The
  /// area may then lie inside what turns or moves with the song.
  final bool isGrabbed;

  /// The screen reader and the keyboard get a slider "Position in song". Only one part of a scene may
  /// have it, and the time in words is then left out for the reader.
  final bool isSpoken;

  /// For a part that is grabbed; nothing when null.
  final VoidCallback? onTap;

  /// A finger came down, or left again: for a part that looks pressed then.
  final ValueChanged<bool>? onTouched;

  /// Of [child], for the ring that the keyboard's focus draws around it.
  final double cornerRadius;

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
    _tellTouched(false);
    if (!_isDragging) return;
    _isDragging = false;
    widget.data.actions.cancelDrag();
  }

  void _tellTouched(bool isTouched) {
    if (mounted) widget.onTouched?.call(isTouched);
  }

  void _tap(TapUpDetails tap) {
    if (widget.isGrabbed) {
      widget.onTap?.call();
    } else {
      widget.data.actions.jumpTo(_shareAt(tap.localPosition).clamp(0.0, 1.0));
    }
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
      onPointerDown: (_) => _tellTouched(true),
      onPointerUp: (_) => _tellTouched(false),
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
        child: DeskSpokenPlace(
          data: widget.data,
          isReachable: widget.isSpoken,
          cornerRadius: widget.cornerRadius,
          child: touch,
        ),
      ),
    );
  }
}

/// The slider "Position in song" for the screen reader and the keyboard, without a touch. For a
/// scene in which no part is dragged; a [DeskDragArea] has it already.
class DeskSpokenPlace extends StatelessWidget {
  const DeskSpokenPlace({
    super.key,
    required this.data,
    this.isReachable = true,
    this.cornerRadius = 10,
    required this.child,
  });

  static const _keyStep = Duration(seconds: 5);

  final DeskSceneData data;

  /// By the keyboard.
  final bool isReachable;

  final double cornerRadius;
  final Widget child;

  KeyEventResult _onKey(KeyEvent event) {
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.arrowUp => 1,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowDown => -1,
      _ => 0,
    };
    if (direction == 0) return KeyEventResult.ignored;
    final now = data.progress.value;
    if (event is! KeyUpEvent && now.length > Duration.zero) {
      final place = now.position + _keyStep * direction;
      final share = place.inMilliseconds / now.length.inMilliseconds;
      data.actions.jumpTo(share.clamp(0.0, 1.0));
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => DeskFocus(
    isReachable: isReachable,
    cornerRadius: cornerRadius,
    onKey: _onKey,
    child: _SpokenPlace(
      data: data,
      l10n: AppLocalizations.of(context),
      step: sliderStepShare(Theme.of(context).platform),
      textDirection: Directionality.of(context),
      child: child,
    ),
  );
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
