import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/bridge/bridge.g.dart' as pg;
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/pigeon_battery_service.dart';

/// Host API that answers like Kotlin's BatteryBridge.
class _RecordingBatteryHostApi extends pg.BatteryHostApi {
  pg.BatteryUse batteryUse = pg.BatteryUse.optimised;
  int openCount = 0;

  @override
  Future<pg.BatteryHelperInfo> getBatteryHelperInfo() async =>
      pg.BatteryHelperInfo(batteryUse: batteryUse, manufacturer: 'Google');

  @override
  Future<void> openBatterySettings() async => openCount++;
}

void main() {
  test('maps every battery state and passes the maker through', () async {
    final host = _RecordingBatteryHostApi();
    final service = PigeonBatteryService(hostApi: host);
    final expected = {
      pg.BatteryUse.optimised: BatteryUse.optimised,
      pg.BatteryUse.unrestricted: BatteryUse.unrestricted,
      pg.BatteryUse.restricted: BatteryUse.restricted,
      pg.BatteryUse.unknown: BatteryUse.unknown,
    };
    for (final MapEntry(:key, :value) in expected.entries) {
      host.batteryUse = key;
      expect(
        await service.read(),
        BatteryHelperInfo(batteryUse: value, manufacturer: 'Google'),
      );
    }
  });

  test('opens the battery settings through the bridge', () async {
    final host = _RecordingBatteryHostApi();
    await PigeonBatteryService(hostApi: host).openBatterySettings();
    expect(host.openCount, 1);
  });
}
