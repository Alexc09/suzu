import 'models.dart';

/// The battery helper's link to Android: the app's battery state, the phone's maker, and the
/// system screen where the user changes it.
abstract interface class BatteryService {
  /// Reads the state now. It changes while the user is in the Settings app, so read it again
  /// when the app comes back.
  Future<BatteryHelperInfo> read();

  /// Opens this app's page in the system Settings app (its "Battery" entry is there), or the
  /// closest screen this phone has.
  Future<void> openBatterySettings();
}
