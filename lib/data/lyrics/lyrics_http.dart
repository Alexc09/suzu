import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// An answer from the lyrics server.
class LyricsHttpResponse {
  const LyricsHttpResponse({required this.statusCode, required this.body, this.retryAfterSec});

  final int statusCode;
  final String body;

  /// The `Retry-After` header in seconds, when the server sent one as a number.
  final int? retryAfterSec;
}

/// Why a request got no answer.
enum LyricsHttpFailure {
  /// The phone is offline (the name lookup or the network itself failed).
  noInternet,

  /// The phone is online but the server did not answer in time, refused, or broke the
  /// connection.
  unreachable,
}

class LyricsHttpException implements Exception {
  const LyricsHttpException(this.failure, this.message);
  final LyricsHttpFailure failure;
  final String message;

  @override
  String toString() => 'LyricsHttpException(${failure.name}: $message)';
}

/// The one way lyrics code reaches the network: plain GET requests. Tests use a fake; the app
/// uses [IoLyricsHttp]. Only LRCLIB lyrics lookups call it.
abstract interface class LyricsHttp {
  /// Sends a GET to [uri] (https only), and follows no redirect. Throws [LyricsHttpException] when no answer came; any
  /// answer, error statuses included, is returned.
  Future<LyricsHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    required Duration timeout,
  });

  void close();
}

/// [LyricsHttp] on dart:io's [HttpClient] (no extra package needed for plain GETs).
class IoLyricsHttp implements LyricsHttp {
  IoLyricsHttp({required Duration connectTimeout})
    : _client = HttpClient()..connectionTimeout = connectTimeout;

  final HttpClient _client;

  @override
  Future<LyricsHttpResponse> get(
    Uri uri, {
    required Map<String, String> headers,
    required Duration timeout,
  }) async {
    if (uri.scheme != 'https') {
      throw ArgumentError.value(uri, 'uri', 'lyrics lookups use https only');
    }
    try {
      return await _send(uri, headers).timeout(timeout);
    } on TimeoutException {
      throw const LyricsHttpException(LyricsHttpFailure.unreachable, 'timed out');
    } on SocketException catch (e) {
      throw LyricsHttpException(socketFailure(e), e.message);
    } on TlsException catch (e) {
      throw LyricsHttpException(LyricsHttpFailure.unreachable, e.message);
    } on HttpException catch (e) {
      throw LyricsHttpException(LyricsHttpFailure.unreachable, e.message);
    } on FormatException catch (e) {
      // A body that is not the gzip it says it is.
      throw LyricsHttpException(LyricsHttpFailure.unreachable, e.message);
    }
  }

  Future<LyricsHttpResponse> _send(Uri uri, Map<String, String> headers) async {
    final request = await _client.getUrl(uri);
    // A redirect could lead to another server, or off https; it counts as an answer without lyrics.
    request.followRedirects = false;
    headers.forEach(request.headers.set);
    final response = await request.close();
    return LyricsHttpResponse(
      statusCode: response.statusCode,
      body: await readLyricsBody(response),
      retryAfterSec: int.tryParse(response.headers.value(HttpHeaders.retryAfterHeader) ?? ''),
    );
  }

  @override
  void close() => _client.close(force: true);
}

/// Far more than any lyrics answer needs; a larger one must not fill the memory.
const maxLyricsBodyBytes = 2 * 1024 * 1024;

/// The text of an answer's [bytes]. Throws [LyricsHttpException], and stops listening, once they
/// are more than [maxLyricsBodyBytes].
Future<String> readLyricsBody(Stream<List<int>> bytes) async {
  final body = BytesBuilder(copy: false);
  await for (final chunk in bytes) {
    body.add(chunk);
    if (body.length > maxLyricsBodyBytes) {
      throw const LyricsHttpException(LyricsHttpFailure.unreachable, 'the answer is too large');
    }
  }
  return utf8.decode(body.takeBytes(), allowMalformed: true);
}

/// Linux/Android `ENETUNREACH`, and the same error on Apple systems (for tests on a Mac).
const _networkUnreachableCodes = {101, 51};

/// Offline or just the server: a failed name lookup or an unreachable network means the phone
/// has no internet; anything else (refused, reset, timed out) is the server.
LyricsHttpFailure socketFailure(SocketException e) {
  final isNameLookup = e.message.contains('Failed host lookup');
  final isNetworkDown = _networkUnreachableCodes.contains(e.osError?.errorCode);
  return isNameLookup || isNetworkDown
      ? LyricsHttpFailure.noInternet
      : LyricsHttpFailure.unreachable;
}
