import '../../../data/config/tuning.dart';

/// The phone brands the battery helper has steps for (design: Samsung, Xiaomi, Pixel, Other).
enum PhoneMaker { samsung, xiaomi, pixel, other }

/// The brand whose steps fit a phone that reports [manufacturer] (`Build.MANUFACTURER`).
/// Matching ignores case and spaces around it; an unknown maker gets [PhoneMaker.other].
PhoneMaker phoneMakerOf(String manufacturer, BatteryHelperTuning tuning) {
  final name = manufacturer.trim().toLowerCase();
  bool isOneOf(List<String> makers) =>
      makers.any((maker) => maker.trim().toLowerCase() == name);
  if (isOneOf(tuning.samsungMakers)) return PhoneMaker.samsung;
  if (isOneOf(tuning.xiaomiMakers)) return PhoneMaker.xiaomi;
  if (isOneOf(tuning.pixelMakers)) return PhoneMaker.pixel;
  return PhoneMaker.other;
}

/// The saved brand name back as a [PhoneMaker]; null for a name this app does not know.
PhoneMaker? phoneMakerNamed(String? name) {
  for (final maker in PhoneMaker.values) {
    if (maker.name == name) return maker;
  }
  return null;
}
