import 'dart:math' as math;

/// Where the Filter tile cuts (design §1j part 9): its amount is the cutoff on a log scale, so each
/// step sounds about the same and more always cuts more away. Kotlin's `TileMeanings` plays the
/// same numbers.
abstract final class FilterCutoff {
  static const double _highestHz = 20000;
  static const double _lowestHz = 20;

  /// 0 low-pass, 1 high-pass, 2 band-pass: the values of `EffectSetting.filterType`.
  static const int lowPass = 0;
  static const int highPass = 1;
  static const int bandPass = 2;

  /// Low-pass: 20 kHz × 0.01^x (50% = 2 kHz). High-pass: 20 Hz × 100^x (50% = 200 Hz).
  static double lowPassHz(int percent) => _highestHz * math.pow(0.01, _share(percent));
  static double highPassHz(int percent) => _lowestHz * math.pow(100, _share(percent));

  /// Band-pass, closing in from both ends: 20 Hz × 35^x to 20 kHz × 0.07^x (50% = 120 Hz–5.3 kHz).
  static (double, double) bandHz(int percent) => (
    _lowestHz * math.pow(35, _share(percent)),
    _highestHz * math.pow(0.07, _share(percent)),
  );

  static double _share(int percent) => percent.clamp(0, 100) / 100;
}
