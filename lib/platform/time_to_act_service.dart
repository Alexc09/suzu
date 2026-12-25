/// Android's "Time to take action" setting (Accessibility).
abstract interface class TimeToActService {
  /// How long a message with a button that normally stays [normal] should stay now: [normal], or
  /// longer when the user asked their phone for that.
  Future<Duration> recommended(Duration normal);
}
