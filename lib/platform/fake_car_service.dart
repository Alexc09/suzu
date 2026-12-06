import 'car_service.dart';

/// In-memory [CarService] for tests and screen work. Like the Kotlin side, the switch starts
/// off and a snapshot replaces the last one.
class FakeCarService implements CarService {
  FakeCarService({this.isAutoPlayOn = false});

  bool isAutoPlayOn;

  /// Every snapshot sent, oldest first.
  final List<String> sentSnapshots = [];

  @override
  Future<void> setCarLibrary(String snapshotJson) async => sentSnapshots.add(snapshotJson);

  @override
  Future<bool> isBluetoothAutoPlayOn() async => isAutoPlayOn;

  @override
  Future<void> setBluetoothAutoPlay(bool isOn) async => isAutoPlayOn = isOn;
}
