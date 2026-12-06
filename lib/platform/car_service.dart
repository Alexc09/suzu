/// The Android Auto browse tree and the Bluetooth auto-play switch, kept on the Kotlin side
/// because the car and a Bluetooth connection may need them while Flutter is not running.
abstract interface class CarService {
  /// Saves the car library snapshot (JSON; format in docs/architecture.md › Android Auto) and
  /// refreshes what a connected car shows.
  Future<void> setCarLibrary(String snapshotJson);

  /// Settings › Car and Bluetooth › "Start playing when Bluetooth connects". Off by default.
  Future<bool> isBluetoothAutoPlayOn();

  Future<void> setBluetoothAutoPlay(bool isOn);
}
