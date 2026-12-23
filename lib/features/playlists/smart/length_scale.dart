import '../../../data/config/tuning.dart' show SmartLengthTuning;

/// The two limits of a Length rule, in seconds; null: no limit on that side.
typedef LengthLimits = ({int? shortest, int? longest});

/// Where the handles of the Length rule's slider can stand: fine steps up to a usual song's length,
/// coarser ones above. The left handle at the first place means no lower limit, the right one at the
/// last place, beyond every stop, no upper limit. The handles stay at least one place apart, so
/// neither can reach the other's "no limit".
class LengthScale {
  LengthScale(SmartLengthTuning tuning)
    : stopSeconds = [
        for (var s = 0; s < tuning.fineUpToSeconds; s += tuning.fineStepSeconds) s,
        for (var s = tuning.fineUpToSeconds; s < tuning.upToSeconds; s += tuning.coarseStepSeconds)
          s,
        tuning.upToSeconds,
      ];

  final List<int> stopSeconds;

  static const int noLowerLimit = 0;
  int get noUpperLimit => stopSeconds.length;

  /// Where the handles stand for [limits]; a limit between two stops (from a backup) shows at the
  /// nearest one.
  ({int low, int high}) placesOf(LengthLimits limits) {
    final low = switch (limits.shortest) {
      null => noLowerLimit,
      final seconds => _nearestPlace(seconds),
    };
    final high = switch (limits.longest) {
      null => noUpperLimit,
      final seconds => _nearestPlace(seconds),
    };
    return (low: low, high: high < low ? low : high);
  }

  /// [limits] after the handles were moved to [low] and [high]. A handle that did not move keeps its
  /// exact limit, also one between two stops.
  LengthLimits moved(LengthLimits limits, {required int low, required int high}) {
    final before = placesOf(limits);
    final hasLowMoved = low != before.low;
    final hasHighMoved = high != before.high;
    final newLow = hasLowMoved && low >= high ? high - 1 : low;
    final newHigh = !hasLowMoved && hasHighMoved && high <= low ? low + 1 : high;
    return (
      shortest: newLow == before.low ? limits.shortest : _limitAt(newLow),
      longest: newHigh == before.high ? limits.longest : _limitAt(newHigh),
    );
  }

  int? _limitAt(int place) =>
      place <= noLowerLimit || place >= noUpperLimit ? null : stopSeconds[place];

  int _nearestPlace(int seconds) {
    // Never 0: that place says there is no limit.
    var nearest = 1;
    for (final (place, stop) in stopSeconds.indexed.skip(1)) {
      if ((stop - seconds).abs() < (stopSeconds[nearest] - seconds).abs()) nearest = place;
    }
    return nearest;
  }
}
