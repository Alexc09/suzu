import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/lyrics/lyrics_http.dart';

void main() {
  test('a character split over two chunks is read whole', () async {
    final bytes = utf8.encode('歌詞 la la');
    expect(
      await readLyricsBody(Stream.fromIterable([bytes.sublist(0, 2), bytes.sublist(2)])),
      '歌詞 la la',
    );
  });

  test('an answer of exactly the limit is read, a larger one is a failed answer', () async {
    final full = Uint8List(maxLyricsBodyBytes)..fillRange(0, maxLyricsBodyBytes, 0x61);
    expect(await readLyricsBody(Stream.value(full)), hasLength(maxLyricsBodyBytes));
    await expectLater(
      readLyricsBody(Stream.fromIterable([full, Uint8List(1)])),
      throwsA(
        isA<LyricsHttpException>().having(
          (e) => e.failure,
          'failure',
          LyricsHttpFailure.unreachable,
        ),
      ),
    );
  });

  test('an endless answer is not read any further', () async {
    var isCancelled = false;
    var sent = 0;
    Stream<List<int>> endless() async* {
      try {
        while (true) {
          sent++;
          yield Uint8List(64 * 1024);
        }
      } finally {
        isCancelled = true;
      }
    }

    await expectLater(readLyricsBody(endless()), throwsA(isA<LyricsHttpException>()));
    expect(isCancelled, isTrue);
    expect(sent, lessThan(40));
  });

  Future<LyricsHttpResponse> lookUpWith(_Client client) => HttpOverrides.runZoned(
    () => IoLyricsHttp(connectTimeout: const Duration(seconds: 1)).get(
      Uri.https('lyrics.example', '/get', {'track_name': 'Made up'}),
      headers: const {},
      timeout: const Duration(seconds: 5),
    ),
    createHttpClient: (_) => client,
  );

  test(
    'a redirect is not followed: it could lead off https, with the song in the address',
    () async {
      final client = _Client(statusCode: 302);
      expect((await lookUpWith(client)).statusCode, 302);
      expect(client.request.followRedirects, isFalse);
    },
  );

  test('a body that can not be unpacked is a failed answer', () async {
    final client = _Client(statusCode: 200, error: const FormatException('Filter error, bad data'));
    await expectLater(lookUpWith(client), throwsA(isA<LyricsHttpException>()));
  });
}

class _Client extends Fake implements HttpClient {
  _Client({required int statusCode, Object? error}) : request = _Request(statusCode, error);

  final _Request request;

  @override
  Duration? connectionTimeout;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => request;
}

class _Request extends Fake implements HttpClientRequest {
  _Request(this._statusCode, this._error);

  final int _statusCode;
  final Object? _error;

  @override
  bool followRedirects = true;

  @override
  final HttpHeaders headers = _Headers();

  @override
  Future<HttpClientResponse> close() async => _Response(_statusCode, _error);
}

class _Headers extends Fake implements HttpHeaders {
  @override
  String? value(String name) => null;
}

class _Response extends StreamView<List<int>> with Fake implements HttpClientResponse {
  _Response(this.statusCode, Object? error)
    : super(error == null ? const Stream.empty() : Stream.error(error));

  @override
  final int statusCode;

  @override
  final HttpHeaders headers = _Headers();
}
