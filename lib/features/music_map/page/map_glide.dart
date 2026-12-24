import 'dart:ui' show lerpDouble;

import 'package:flutter/animation.dart';

import '../../../core/theme/app_motion.dart';

/// How far the town has come to the neighbourhood (0 to 1), and how much of the town and of the
/// open neighbourhood can be seen.
typedef _Look = ({double near, double town, double inside});

const _Look _closed = (near: 0, town: 1, inside: 0);
const _Look _open = (near: 1, town: 0, inside: 1);

/// The way into a neighbourhood and out of it. The town comes near and fades while the inside comes
/// up, each at its own time; turned round on the way, everything goes on from where it is.
class MapGlide {
  MapGlide(TickerProvider vsync)
    : _run = AnimationController(vsync: vsync, duration: AppMotion.mapGlide, value: 1);

  final AnimationController _run;
  bool _isOpening = false;
  _Look _from = _closed;

  static final _townFade = _part(0, 420);
  static final _insideComes = _part(200, 580);
  static final _insideGoes = _part(160, 520);

  static Interval _part(int from, int to) {
    final all = AppMotion.mapGlide.inMilliseconds;
    return Interval(from / all, to / all);
  }

  late final Animation<double> near = _Reading(() => _look.near).animate(_run);
  late final Animation<double> town = _Reading(() => _look.town).animate(_run);
  late final Animation<double> inside = _Reading(() => _look.inside).animate(_run);

  /// Calls [listener] each time a glide has arrived. Not after a jump.
  void onArrived(VoidCallback listener) => _run.addStatusListener((status) {
    if (status.isCompleted) listener();
  });

  _Look get _look {
    final to = _isOpening ? _open : _closed;
    final time = _run.value;
    double at(double from, double to, Curve curve) => lerpDouble(from, to, curve.transform(time))!;
    return (
      near: at(_from.near, to.near, AppMotion.mapGlideCurve),
      town: at(_from.town, to.town, _townFade),
      inside: at(_from.inside, to.inside, _isOpening ? _insideComes : _insideGoes),
    );
  }

  /// [isOther]: another neighbourhood than the one that is still going out, so it starts at the
  /// whole town.
  void open({required bool isOther, required bool jumps}) {
    _from = isOther ? _closed : _look;
    _go(isOpening: true, jumps: jumps);
  }

  void close({required bool jumps}) {
    _from = _look;
    _go(isOpening: false, jumps: jumps);
  }

  void _go({required bool isOpening, required bool jumps}) {
    _isOpening = isOpening;
    if (jumps) {
      _run.value = 1;
    } else {
      _run.forward(from: 0);
    }
  }

  void dispose() => _run.dispose();
}

class _Reading extends Animatable<double> {
  _Reading(this._read);

  final double Function() _read;

  @override
  double transform(double t) => _read();
}
