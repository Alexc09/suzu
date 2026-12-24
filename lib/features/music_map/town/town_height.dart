import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

/// The biggest text on a sign, as a multiple of its normal size.
const largestSignScale = 1.3;

/// The land that each neighbourhood needs, in square dp, or signs lose their song counts or end up
/// far from their patches: at normal text and at [largestSignScale]. Measured on 1,000 made-up towns
/// for each size.
const _landPerPlace = (normal: 11700.0, largest: 18000.0);

/// Any town, and an open neighbourhood, is at least this high.
const _least = (normal: 280.0, largest: 400.0);

/// How far the signs' text of [textScale] has grown: 0 at normal text, 1 at [largestSignScale].
double signGrowth(double textScale) =>
    (textScale.clamp(1, largestSignScale) - 1) / (largestSignScale - 1);

double leastStageHeight(double growth) => lerpDouble(_least.normal, _least.largest, growth)!;

/// The least height of a town with [places] neighbourhoods that is [width] wide.
double leastTownHeight({required int places, required double width, required double growth}) {
  final land = places * lerpDouble(_landPerPlace.normal, _landPerPlace.largest, growth)!;
  return math.max(leastStageHeight(growth), width <= 0 ? 0 : land / width);
}
