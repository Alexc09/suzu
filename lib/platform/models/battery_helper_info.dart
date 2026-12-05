import 'package:flutter/foundation.dart';

/// Whether Android may limit the app in the background to save battery.
enum BatteryUse {
  /// Android's default: it may stop the music after a while.
  optimised,

  /// Exempt from battery optimisation ("Unrestricted" / "Don't optimise").
  unrestricted,

  /// The user restricted the app's background use: Android stops it in the background.
  restricted,

  /// The app could not check.
  unknown,
}

/// What the battery helper reads from the phone.
@immutable
class BatteryHelperInfo {
  const BatteryHelperInfo({
    required this.batteryUse,
    required this.manufacturer,
  });

  final BatteryUse batteryUse;

  /// The phone's maker as Android reports it (`Build.MANUFACTURER`), e.g. `samsung`.
  final String manufacturer;

  @override
  bool operator ==(Object other) =>
      other is BatteryHelperInfo &&
      other.batteryUse == batteryUse &&
      other.manufacturer == manufacturer;

  @override
  int get hashCode => Object.hash(batteryUse, manufacturer);
}
