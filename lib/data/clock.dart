/// Gives the current time. Logic that depends on "now" takes a [Clock] so
/// tests can fix the time.
///
/// The architecture plans a shared `Clock` in `lib/core/`; when it lands,
/// this typedef should be replaced by it.
typedef Clock = DateTime Function();

/// The real clock.
DateTime systemClock() => DateTime.now();
