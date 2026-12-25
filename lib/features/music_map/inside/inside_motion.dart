import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/app_motion.dart';
import '../bubbles/bubble_field.dart';
import '../bubbles/bubble_tuning.dart';
import '../layout/disc.dart';
import '../layout/song_spots.dart';
import '../layout/stable_random.dart';
import 'cover_float.dart';

/// The covers come in one after another, once the view has moved into the neighbourhood.
const _firstEnters = 0.24;
const _nextEnters = 0.022;
const _enterSeconds = 0.52;
const _enterScale = 0.7;
const _enterRise = 14.0;

/// The dragged cover grows to this size.
const _draggedScale = 1.08;

/// With Remove animations there are no frames to wait for: the covers make room in steps this long.
const _straightStep = Duration(milliseconds: 50);

/// The floating has numbers of its own, apart from those of the spots.
const _floatSeedStep = 7;

/// Where each round button of an open neighbourhood is drawn right now. Time comes in through
/// [advance]; listeners only paint again, nothing is built or laid out.
class InsideMotion extends ChangeNotifier {
  /// [centre] is the middle of the oval in the widget. Without [enters] the covers are there at
  /// once.
  InsideMotion({
    required HoodSpots spots,
    required this.centre,
    required Size moreLabel,
    required int seed,
    required bool reduceMotion,
    required bool enters,
    required this.onSettled,
    this.tuning = const BubbleTuning(),
  }) : _oval = spots.oval,
       _reduceMotion = reduceMotion,
       _discs = [
         for (final spot in spots.songs) _discAt(spot),
         if (spots.more != null) _discAt(spots.more!, label: moreLabel),
       ] {
    final random = SeededRandom(seed + _floatSeedStep);
    _covers = [for (final _ in _discs) _Cover(CoverFloat(random))];
    _entered = reduceMotion || !enters;
    _field = _newField();
  }

  static Disc _discAt(SongSpot spot, {Size label = Size.zero}) => Disc(
    x: spot.centre.dx,
    y: spot.centre.dy,
    radius: spot.diameter / 2,
    labelWidth: label.width,
    labelHeight: label.height,
  );

  final Offset centre;

  /// The covers have all come in, or the last drag has come to rest: apart from the floating they
  /// stay where they are now.
  final VoidCallback onSettled;
  final BubbleTuning tuning;
  final PatchOval _oval;
  final List<Disc> _discs;
  late final List<_Cover> _covers;
  late BubbleField _field;
  bool _reduceMotion;
  late bool _entered;

  /// The button under the finger, from the first touch on.
  int? _held;

  /// The button dragged last, on top until it is back at its usual size.
  int? _lifted;
  bool _wasBusy = false;

  /// The button that follows the finger, or null (also while the finger may still be tapping).
  int? get dragged => _field.dragged;

  /// True from the first touch until everything has come to rest: which song is on which spot
  /// must not change now.
  bool get isBusy => _held != null || _lifted != null || _field.isActive;

  /// True while [advance] must be called on every frame: the covers come in or [isBusy]. Otherwise
  /// they only float, slowly enough for steps of [AppMotion.mapFrame].
  bool get needsEveryFrame => !_entered || isBusy;

  /// Time passed, for the glow and the bars of the song playing.
  double get seconds => _seconds;
  double _seconds = 0;

  int get count => _discs.length;
  double diameterOf(int index) => _discs[index].radius * 2;

  /// With Remove animations everything stands still, where it is now.
  set reduceMotion(bool value) {
    if (value == _reduceMotion) return;
    _reduceMotion = value;
    if (value) _entered = true;
    _field = _newField();
    _held = null;
    _lifted = null;
    for (final cover in _covers) {
      cover.putDown();
    }
    _wasBusy = false;
    notifyListeners();
  }

  BubbleField _newField() =>
      BubbleField(discs: _discs, oval: _oval, tuning: tuning, reduceMotion: _reduceMotion);

  /// Lets [elapsed] pass: the time since the step before.
  void advance(Duration elapsed) {
    final step = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    _seconds += step;
    for (final (i, cover) in _covers.indexed) {
      if (i != dragged) cover.floated += step;
      cover.growFor(step);
    }
    _field.advance(elapsed);
    if (dragged == null && _lifted != null && _covers[_lifted!].isUsualSize) _lifted = null;
    notifyListeners();
    _tellWhenSettled();
    if (_entered || _enteredShare(count - 1) < 1) return;
    _entered = true;
    onSettled();
  }

  void _tellWhenSettled() {
    final settled = _wasBusy && !isBusy;
    _wasBusy = isBusy;
    if (settled) onSettled();
  }

  /// A finger goes down at [point]. True when it is on a button, [current] being the song playing.
  bool grab(Offset point, {int? current}) {
    if (_held != null) return false;
    final index = buttonAt(point, current: current);
    if (index == null) return false;
    _held = index;
    _wasBusy = true;
    _field.grab(index, point);
    return true;
  }

  void dragTo(Offset point) {
    if (_held == null) return;
    final wasDragged = dragged != null;
    _field.dragTo(point);
    final index = dragged;
    if (index == null) return;
    if (!wasDragged) _lift(index);
    if (_reduceMotion) _field.advance(_straightStep);
    notifyListeners();
  }

  /// The finger goes up, or the touch is [cancelled]. Gives the button that was tapped; null after
  /// a drag, and when a new layout took the button away from the finger.
  int? release({bool cancelled = false}) {
    final index = _held;
    if (index == null) return null;
    _held = null;
    final wasDrag = _field.release(cancelled: cancelled);
    if (wasDrag) {
      _covers[index].growTo(1, atOnce: _reduceMotion);
      if (_reduceMotion) {
        _lifted = null;
        while (_field.isActive) {
          _field.advance(_straightStep);
        }
      }
      notifyListeners();
    }
    _tellWhenSettled();
    return wasDrag || cancelled ? null : index;
  }

  void _lift(int index) {
    _lifted = index;
    _covers[index].growTo(_draggedScale, atOnce: _reduceMotion);
  }

  /// The buttons from the lowest to the highest: the song playing, [current], is above its
  /// neighbours for its light, and the dragged one above all.
  Iterable<int> stack({int? current}) sync* {
    for (var i = 0; i < count; i++) {
      if (i != current && i != _lifted) yield i;
    }
    if (current != null && current != _lifted) yield current;
    if (_lifted != null) yield _lifted!;
  }

  /// The middle of button [index].
  Offset positionOf(int index) {
    final place = centre + _field.positionOf(index);
    return _reduceMotion ? place : place + _covers[index].offset;
  }

  double _enteredShare(int index) =>
      ((_seconds - _firstEnters - index * _nextEnters) / _enterSeconds).clamp(0.0, 1.0);

  double opacityOf(int index) => _entered ? 1 : _enteredShare(index);

  Matrix4 transformOf(int index) {
    var middle = positionOf(index);
    var scale = _covers[index].size;
    if (!_entered) {
      final share = _enterCurve.transform(_enteredShare(index));
      scale *= _enterScale + (1 - _enterScale) * share;
      middle += Offset(0, _enterRise * (1 - share));
    }
    final corner = middle - Offset(1, 1) * (_discs[index].radius * scale);
    return Matrix4.translationValues(corner.dx, corner.dy, 0)..scaleByDouble(scale, scale, 1, 1);
  }

  static final Curve _enterCurve = AppMotion.bouncy.curve;

  /// The button at [point], with the words under "and N more", or null.
  int? buttonAt(Offset point, {int? current}) {
    for (final i in stack(current: current).toList().reversed) {
      final disc = _discs[i];
      final from = point - positionOf(i);
      final onWords =
          disc.hasLabel &&
          from.dx.abs() <= disc.labelWidth / 2 &&
          from.dy >= 0 &&
          from.dy <= disc.radius + disc.labelHeight;
      if ((onWords || from.distance <= disc.radius) && opacityOf(i) > 0) return i;
    }
    return null;
  }
}

class _Cover {
  _Cover(this._float);

  final CoverFloat _float;

  /// Seconds it has floated.
  double floated = 0;

  Offset get offset => _float.at(floated);

  /// Its size now, as a share of its usual one.
  double get size => _growing?.x(_grownFor) ?? _size;
  double _size = 1;
  SpringSimulation? _growing;
  double _grownFor = 0;

  bool get isUsualSize => _growing == null && _size == 1;

  void putDown() => growTo(1, atOnce: true);

  void growTo(double size, {required bool atOnce}) {
    final from = this.size;
    final speed = _growing?.dx(_grownFor) ?? 0;
    _size = size;
    _grownFor = 0;
    _growing = atOnce ? null : SpringSimulation(AppMotion.bouncy.description, from, size, speed);
  }

  void growFor(double seconds) {
    if (_growing == null) return;
    _grownFor += seconds;
    if (_growing!.isDone(_grownFor)) _growing = null;
  }
}
