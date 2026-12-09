import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while the app shows something to read along with.
abstract interface class ScreenAwakeService {
  Future<void> setKeepsOn(bool keepsOn);
}

class WakelockScreenAwakeService implements ScreenAwakeService {
  const WakelockScreenAwakeService();

  @override
  Future<void> setKeepsOn(bool keepsOn) => WakelockPlus.toggle(enable: keepsOn);
}
