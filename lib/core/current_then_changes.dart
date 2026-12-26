import 'dart:async';

/// What [current] gives when somebody starts to listen, then every one of [changes].
///
/// `yield current; yield* changes;` starts to listen to [changes] only after the first value was
/// taken. A change in between is lost, and with a page that is covered at that moment (Riverpod
/// pauses it) that can be a long time.
Stream<T> currentThenChanges<T>(T Function() current, Stream<T> changes) =>
    Stream.multi((listener) {
      listener.add(current());
      final subscription = changes.listen(
        listener.add,
        onError: listener.addError,
        onDone: listener.close,
      );
      listener
        ..onPause = subscription.pause
        ..onResume = subscription.resume
        ..onCancel = subscription.cancel;
    });
