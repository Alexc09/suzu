import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// "Dim at night" dims from this hour on.
const int deskDimFromHour = 22;

/// Until this hour.
const int deskDimToHour = 7;

bool isDeskDimHour(DateTime time) => time.hour >= deskDimFromHour || time.hour < deskDimToHour;

/// Whether the desk page is dark and dim: by the hour, or as the Night button says.
@immutable
class DeskNight {
  const DeskNight({required this.isAutomaticallyOn, this.choice});

  /// What the hour and the switch "Dim at night" say.
  final bool isAutomaticallyOn;

  /// What the Night button says, until [isAutomaticallyOn] changes. Never saved: a phone made light
  /// in one night still dims in the next.
  final bool? choice;

  bool get isNight => choice ?? isAutomaticallyOn;

  /// The Night button was pressed.
  DeskNight toggled() => DeskNight(isAutomaticallyOn: isAutomaticallyOn, choice: !isNight);

  /// At another time, or after the switch.
  DeskNight follow({required bool isAutomaticallyOn}) => isAutomaticallyOn == this.isAutomaticallyOn
      ? this
      : DeskNight(isAutomaticallyOn: isAutomaticallyOn);
}

/// How far the scene stands from its place, so that no still part burns into the screen.
const List<Offset> _driftSteps = [Offset.zero, Offset(5, -4), Offset(-4, 5), Offset(-5, -3)];
const int _minutesPerDriftStep = 8;

Offset deskDriftAt(DateTime time) {
  final epochMinutes = time.millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;
  return _driftSteps[epochMinutes ~/ _minutesPerDriftStep % _driftSteps.length];
}
