import 'dart:collection';

import 'package:music_player/data/lyrics/lyrics_http.dart';

/// A [LyricsHttp] that answers from a script and records every request. No network.
class FakeLyricsHttp implements LyricsHttp {
  /// Answers in order: a [LyricsHttpResponse] or a [LyricsHttpException] to throw.
  final Queue<Object> answers = Queue();
  final List<({Uri uri, Map<String, String> headers})> requests = [];
  bool isClosed = false;

  /// Runs while a request is on its way, before its answer.
  Future<void> Function()? onRequest;

  void answer(int statusCode, String body, {int? retryAfterSec}) => answers.add(
    LyricsHttpResponse(statusCode: statusCode, body: body, retryAfterSec: retryAfterSec),
  );

  void fail(LyricsHttpFailure failure) => answers.add(LyricsHttpException(failure, 'test'));

  @override
  Future<LyricsHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    required Duration timeout,
  }) async {
    requests.add((uri: uri, headers: headers));
    await onRequest?.call();
    if (answers.isEmpty) throw StateError('unexpected request: $uri');
    final next = answers.removeFirst();
    if (next is LyricsHttpException) throw next;
    return next as LyricsHttpResponse;
  }

  @override
  void close() => isClosed = true;
}
