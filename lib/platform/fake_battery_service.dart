import 'package:flutter/services.dart';

import 'battery_service.dart';
import 'models.dart';

/// In-memory [BatteryService] for tests and screen work. The test sets what the "phone"
/// reports, and can change it between reads like a user who went to Settings and came back.
class FakeBatteryService implements BatteryService {
  FakeBatteryService({
    this.batteryUse = BatteryUse.optimised,
    this.manufacturer = 'samsung',
  });

  BatteryUse batteryUse;
  String manufacturer;

  /// False makes [openBatterySettings] fail like a phone with no settings screen to open.
  bool canOpenSettings = true;

  int readCount = 0;
  int openCount = 0;

  @override
  Future<BatteryHelperInfo> read() async {
    readCount++;
    return BatteryHelperInfo(
      batteryUse: batteryUse,
      manufacturer: manufacturer,
    );
  }

  @override
  Future<void> openBatterySettings() async {
    if (!canOpenSettings) {
      throw PlatformException(code: 'ActivityNotFoundException');
    }
    openCount++;
  }
}
