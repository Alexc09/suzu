import 'dart:ui' show lerpDouble;

/// The biggest text on a sign, as a multiple of its normal size.
const largestSignScale = 1.3;

/// Any town, and an open neighbourhood, is at least this high: at normal text and at
/// [largestSignScale].
const _least = (normal: 280.0, largest: 400.0);

/// How far the signs' text of [textScale] has grown: 0 at normal text, 1 at [largestSignScale].
double signGrowth(double textScale) =>
    (textScale.clamp(1, largestSignScale) - 1) / (largestSignScale - 1);

double leastStageHeight(double growth) => lerpDouble(_least.normal, _least.largest, growth)!;
