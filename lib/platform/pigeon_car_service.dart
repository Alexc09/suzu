import 'bridge/bridge.g.dart' as pg;
import 'car_service.dart';

/// [CarService] backed by the Kotlin CarBridge.
class PigeonCarService implements CarService {
  PigeonCarService({pg.CarHostApi? hostApi}) : _hostApi = hostApi ?? pg.CarHostApi();

  final pg.CarHostApi _hostApi;

  @override
  Future<void> setCarLibrary(String snapshotJson) => _hostApi.setCarLibrary(snapshotJson);

  @override
  Future<bool> isBluetoothAutoPlayOn() => _hostApi.isBluetoothAutoPlayOn();

  @override
  Future<void> setBluetoothAutoPlay(bool isOn) => _hostApi.setBluetoothAutoPlay(isOn);
}
