import 'battery_service.dart';
import 'bridge/bridge.g.dart' as pg;
import 'models.dart';

/// [BatteryService] backed by the Kotlin BatteryBridge.
class PigeonBatteryService implements BatteryService {
  PigeonBatteryService({pg.BatteryHostApi? hostApi})
    : _hostApi = hostApi ?? pg.BatteryHostApi();

  final pg.BatteryHostApi _hostApi;

  @override
  Future<BatteryHelperInfo> read() async {
    final info = await _hostApi.getBatteryHelperInfo();
    return BatteryHelperInfo(
      batteryUse: switch (info.batteryUse) {
        pg.BatteryUse.optimised => BatteryUse.optimised,
        pg.BatteryUse.unrestricted => BatteryUse.unrestricted,
        pg.BatteryUse.restricted => BatteryUse.restricted,
        pg.BatteryUse.unknown => BatteryUse.unknown,
      },
      manufacturer: info.manufacturer,
    );
  }

  @override
  Future<void> openBatterySettings() => _hostApi.openBatterySettings();
}
