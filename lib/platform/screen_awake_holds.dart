import 'package:flutter/foundation.dart';

import 'screen_awake_service.dart';

/// The screen stays on while at least one part of the app holds it, so that one part that lets go
/// never switches off what another one needs.
class ScreenAwakeHolds {
  ScreenAwakeHolds(this._service);

  final ScreenAwakeService _service;
  final Set<Object> _holders = {};

  /// A [holder] that [keepsOn] must let go again before it is gone.
  void set(Object holder, {required bool keepsOn}) {
    final wasOn = _holders.isNotEmpty;
    keepsOn ? _holders.add(holder) : _holders.remove(holder);
    final isOn = _holders.isNotEmpty;
    if (isOn == wasOn) return;
    // Not worth a message: without it the screen only goes dark as usual.
    _service
        .setKeepsOn(isOn)
        .catchError((Object error) => debugPrint('Keeping the screen on: $error'));
  }
}
