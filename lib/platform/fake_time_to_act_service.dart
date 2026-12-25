import 'time_to_act_service.dart';

/// In-memory [TimeToActService]. As on Android, the user's [longerTime] only ever makes a message
/// stay longer.
class FakeTimeToActService implements TimeToActService {
  /// What the user picked in the phone's settings; null for "Default".
  Duration? longerTime;

  @override
  Future<Duration> recommended(Duration normal) async {
    final longer = longerTime;
    return longer != null && longer > normal ? longer : normal;
  }
}
