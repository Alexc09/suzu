import 'dart:async';

import 'contrast_service.dart';

/// In-memory [ContrastService]; [turn] is the user changing the phone's setting.
class FakeContrastService implements ContrastService {
  bool _isOn = false;
  final _changes = StreamController<bool>.broadcast();

  void turn({required bool isOn}) {
    _isOn = isOn;
    _changes.add(isOn);
  }

  @override
  Stream<bool> watchHighContrastText() async* {
    yield _isOn;
    yield* _changes.stream;
  }

  void dispose() => _changes.close();
}
