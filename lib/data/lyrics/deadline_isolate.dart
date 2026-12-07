import 'dart:async';
import 'dart:isolate';

/// Runs [job] in its own isolate and gives its result, or null when it fails or is not done
/// after [deadline]. The isolate is then killed, even in the middle of a loop, which
/// `Isolate.run` can't do. [job] and its result must be sendable between isolates.
Future<R?> runInIsolateWithDeadline<R extends Object>(
  R Function() job, {
  required Duration deadline,
}) async {
  // Gets the result, an uncaught error (a list) or the exit (null), whichever is first.
  final port = ReceivePort();
  Isolate? isolate;
  try {
    isolate = await Isolate.spawn(
      _runJob<R>,
      (job: job, result: port.sendPort),
      onError: port.sendPort,
      onExit: port.sendPort,
    );
    final message = await port.first.timeout(deadline);
    return message is _Result<R> ? message.value : null;
  } on TimeoutException {
    return null;
  } on IsolateSpawnException {
    return null;
  } finally {
    isolate?.kill(priority: Isolate.immediate);
    port.close();
  }
}

class _Result<R> {
  const _Result(this.value);
  final R value;
}

void _runJob<R extends Object>(({R Function() job, SendPort result}) message) =>
    Isolate.exit(message.result, _Result<R>(message.job()));
