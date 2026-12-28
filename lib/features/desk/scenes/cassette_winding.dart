import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../desk_scene.dart';

/// Winds the song back or on while a key of the cassette deck is held. The scene shows the new place
/// all the while; the player jumps once, when the key is let go.
class CassetteWinding {
  CassetteWinding({required this._dataOf, required this._onChanged});

  static const int _speed = 8;
  static const _songStep = Duration(milliseconds: 100);
  static const _reelTurn = Duration(milliseconds: 350);

  /// The reels move this often for each step of the song: with fewer steps the six teeth of a hub
  /// would seem to turn the other way.
  static const int _reelStepsPerSongStep = 6;

  /// Winding on stops so long before the end: a jump to the very end would start the next song.
  static const endGap = Duration(seconds: 1);

  final DeskSceneData Function() _dataOf;

  /// [isWinding] is another one.
  final VoidCallback _onChanged;

  /// How far the winding has turned the reels, in turns.
  final ValueNotifier<double> turns = ValueNotifier(0);

  Timer? _timer;
  bool _isWinding = false;
  bool _isShown = false;
  late int _direction;
  late Duration _position;
  late Duration _length;
  int _reelSteps = 0;

  /// From the start until the key is let go, also while the tape stands at its end.
  bool get isWinding => _isWinding;

  /// [direction] is -1 for back and 1 for on. Does nothing where there is no way to go.
  void start(int direction, {required bool turnsReels}) {
    if (_isWinding) return;
    final now = _dataOf().progress.value;
    _direction = direction;
    _position = now.position;
    _length = now.length;
    if (_length <= Duration.zero || _isAtEnd) return;
    _isWinding = true;
    _reelSteps = 0;
    _dataOf().actions.beginDrag(_share);
    _isShown = _dataOf().progress.value.isHeld;
    _timer = Timer.periodic(_songStep ~/ _reelStepsPerSongStep, (_) => _step(turnsReels));
    _onChanged();
  }

  Duration get _lastPlace => _length - endGap;

  bool get _isAtEnd => _direction < 0 ? _position <= Duration.zero : _position >= _lastPlace;

  double get _share => _position.inMicroseconds / _length.inMicroseconds;

  void _step(bool turnsReels) {
    final hasOtherSong = _isShown && !_dataOf().progress.value.isHeld;
    if (hasOtherSong) return _finish();
    if (!SchedulerBinding.instance.framesEnabled) return cancel();
    if (turnsReels) {
      final step = _songStep.inMicroseconds / _reelStepsPerSongStep / _reelTurn.inMicroseconds;
      turns.value += _direction * step;
    }
    _reelSteps++;
    if (_reelSteps % _reelStepsPerSongStep == 0) _moveSong();
  }

  void _moveSong() {
    _position += _songStep * _speed * _direction;
    if (_isAtEnd) {
      _position = _direction < 0 ? Duration.zero : _lastPlace;
      _timer?.cancel();
    }
    _dataOf().actions.moveDrag(_share);
  }

  /// The key was let go: the player jumps to where the tape is.
  void letGo() {
    if (!_isWinding) return;
    _finish();
    _dataOf().actions.endDrag();
  }

  /// Back to where the song is.
  void cancel() {
    if (!_isWinding) return;
    _finish();
    _dataOf().actions.cancelDrag();
  }

  void _finish() {
    _timer?.cancel();
    _isWinding = false;
    _onChanged();
  }

  void dispose() {
    _timer?.cancel();
    // Another scene came or the phone was turned. Later: nothing may rebuild right now.
    if (_isWinding) scheduleMicrotask(_dataOf().actions.cancelDrag);
    _isWinding = false;
    turns.dispose();
  }
}
