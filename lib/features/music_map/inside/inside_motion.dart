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

  /// The covers have all come in: apart from the floating they stay where they are now.
  final VoidCallback onSettled;
  final BubbleTuning tuning;
  final PatchOval _oval;
  final List<Disc> _discs;
  late final List<_Cover> _covers;
  late BubbleField _field;
  bool _reduceMotion;
  late bool _entered;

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
    notifyListeners();
  }

  BubbleField _newField() =>
      BubbleField(discs: _discs, oval: _oval, tuning: tuning, reduceMotion: _reduceMotion);

  /// Lets [elapsed] pass: the time since the frame before.
  void advance(Duration elapsed) {
    final step = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    _seconds += step;
    for (final cover in _covers) {
      cover.floated += step;
    }
    _field.advance(elapsed);
    notifyListeners();
    if (_entered || _enteredShare(count - 1) < 1) return;
    _entered = true;
    onSettled();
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
    var scale = 1.0;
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
  int? buttonAt(Offset point) {
    for (var i = count - 1; i >= 0; i--) {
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
}
