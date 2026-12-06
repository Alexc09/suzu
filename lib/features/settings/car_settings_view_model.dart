import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../platform/providers.dart';

/// Settings › Car and Bluetooth › "Start playing when Bluetooth connects". The playback service
/// keeps the value (it needs it while the app is closed); this reads and changes it there.
class BluetoothAutoPlayViewModel extends AsyncNotifier<bool> {
  @override
  Future<bool> build() => ref.read(carServiceProvider).isBluetoothAutoPlayOn();

  /// Shows the new value at once; if saving fails, the switch goes back and the error is
  /// reported.
  Future<void> setOn(bool isOn) async {
    final previous = state.value ?? false;
    state = AsyncData(isOn);
    try {
      await ref.read(carServiceProvider).setBluetoothAutoPlay(isOn);
    } on PlatformException catch (error, stack) {
      state = AsyncData(previous);
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'car settings',
          context: ErrorDescription('while saving the Bluetooth auto-play switch'),
        ),
      );
    }
  }
}

final bluetoothAutoPlayProvider = AsyncNotifierProvider<BluetoothAutoPlayViewModel, bool>(
  BluetoothAutoPlayViewModel.new,
);
