import 'dart:async';

import 'package:flutter/foundation.dart';

import 'desk_scene.dart';

/// Where the song is on the desk: the player's place, or a finger's while it drags. After a jump it
/// stays at the new place until the player is there too, so that the old one never flashes back.
class DeskSongPlace {
  DeskSongPlace({required this._jump});

  /// A player that has not jumped by then never will.
  static const longestJump = Duration(seconds: 2);

  /// The player reports whole seconds, and plays on while it jumps.
  static const _nearNewPlace = Duration(seconds: 1);
  static const _nearOldPlace = Duration(seconds: 3);

  final Future<void> Function(Duration position) _jump;
  final ValueNotifier<DeskProgress> _shown = ValueNotifier(DeskProgress.none);

  int? _songId;
  DeskProgress _reported = DeskProgress.none;

  /// Null while no finger drags.
  double? _draggedShare;

  /// Set until the player is there.
  Duration? _jumpTarget;
  Duration _jumpStart = Duration.zero;
  Timer? _jumpLimit;

  ValueListenable<DeskProgress> get progress => _shown;

  bool get _canJump => _songId != null && _reported.length > Duration.zero;

  /// The player's own place. Without a song the last one stays as it is.
  void follow(int? songId, DeskProgress now) {
    final isOtherSong = songId != _songId;
    _songId = songId;
    if (songId != null) _reported = now;
    if (isOtherSong || !_canJump) {
      _draggedShare = null;
      _forgetJump();
    } else if (_hasJumped) {
      _forgetJump();
    }
    _show();
  }

  bool get _hasJumped {
    final target = _jumpTarget;
    if (target == null) return false;
    bool isNear(Duration place, Duration reach) => (_reported.position - place).abs() <= reach;
    return isNear(target, _nearNewPlace) || !isNear(_jumpStart, _nearOldPlace);
  }

  void beginDrag(double share) {
    if (!_canJump) return;
    _forgetJump();
    _draggedShare = share.clamp(0.0, 1.0);
    _show();
  }

  /// Does nothing once the song changed under the finger.
  void moveDrag(double share) {
    if (_draggedShare == null) return;
    _draggedShare = share.clamp(0.0, 1.0);
    _show();
  }

  void endDrag() {
    final share = _draggedShare;
    if (share == null) return;
    _draggedShare = null;
    jumpTo(share);
  }

  void cancelDrag() {
    if (_draggedShare == null) return;
    _draggedShare = null;
    _show();
  }

  void jumpTo(double share) {
    if (!_canJump) return;
    final target = _reported.length * share.clamp(0.0, 1.0);
    _forgetJump();
    _jumpStart = _reported.position;
    // In whole seconds, as the player's place will be shown.
    _jumpTarget = Duration(seconds: target.inSeconds);
    _jumpLimit = Timer(longestJump, _giveUpJump);
    _show();
    _jump(target).catchError((Object error) {
      debugPrint('A jump in the song: $error');
      _giveUpJump();
    });
  }

  void _giveUpJump() {
    if (_jumpTarget == null) return;
    _forgetJump();
    _show();
  }

  void _forgetJump() {
    _jumpTarget = null;
    _jumpLimit?.cancel();
  }

  void _show() {
    final length = _reported.length;
    _shown.value = switch ((_draggedShare, _jumpTarget)) {
      (final share?, _) => DeskProgress(length * share, length, isHeld: true),
      (_, final target?) => DeskProgress(target, length),
      _ => _reported,
    };
  }

  void dispose() {
    _draggedShare = null;
    _forgetJump();
    _shown.dispose();
  }
}
