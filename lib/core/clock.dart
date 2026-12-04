import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Now" for logic that depends on time (Home mix scoring, play stats), so tests can fix it.
abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A clock that always says [time]; for tests and previews.
class FixedClock implements Clock {
  FixedClock(this.time);

  DateTime time;

  @override
  DateTime now() => time;
}

/// The app's clock. Tests override it with a [FixedClock].
final clockProvider = Provider<Clock>((ref) => const SystemClock());
