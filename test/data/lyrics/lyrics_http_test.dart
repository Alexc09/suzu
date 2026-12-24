import 'dart:async';
import 'dart:convert';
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
}
