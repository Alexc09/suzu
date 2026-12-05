import '../core/clock.dart' as core;

/// Gives the current time. Logic in `lib/data/` that depends on "now" takes a
/// [Clock] so tests can fix the time. `clockProvider` in providers.dart fills
/// it from the app's one clock (`lib/core/clock.dart`).
typedef Clock = DateTime Function();

/// The real clock.
DateTime systemClock() => const core.SystemClock().now();
