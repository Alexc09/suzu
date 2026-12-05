part of 'tuning.dart';

/// The battery helper: which `Build.MANUFACTURER` values get which maker's steps. Makers sell
/// phones under several brands (Xiaomi also as Redmi and POCO), and new ones appear, so the
/// names live here. Matching ignores case; any other maker gets the "Other" steps.
class BatteryHelperTuning {
  const BatteryHelperTuning({
    this.samsungMakers = const ['samsung'],
    this.xiaomiMakers = const ['xiaomi', 'redmi', 'poco'],
    this.pixelMakers = const ['google'],
  });

  factory BatteryHelperTuning._read(_Reader r) {
    const d = BatteryHelperTuning();
    return BatteryHelperTuning(
      samsungMakers: r.words('samsungMakers', d.samsungMakers),
      xiaomiMakers: r.words('xiaomiMakers', d.xiaomiMakers),
      pixelMakers: r.words('pixelMakers', d.pixelMakers),
    );
  }

  final List<String> samsungMakers;
  final List<String> xiaomiMakers;
  final List<String> pixelMakers;
}
