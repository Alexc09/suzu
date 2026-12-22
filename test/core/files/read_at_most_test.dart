import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/files/read_at_most.dart';

void main() {
  late int chunksRead;
  setUp(() => chunksRead = 0);

  Stream<List<int>> chunks(int count) async* {
    for (var i = 0; i < count; i++) {
      chunksRead++;
      yield [i, i];
    }
  }

  test('a file within the limit is read whole', () async {
    expect(await readAtMost(maxBytes: 6, length: 6, openRead: () => chunks(3)), [0, 0, 1, 1, 2, 2]);
  });

  test('a file known to be bigger is not opened', () async {
    expect(await readAtMost(maxBytes: 6, length: 7, openRead: () => chunks(100)), isNull);
    expect(chunksRead, 0);
  });

  test('a bigger file of unknown or wrong length is read no further than the limit', () async {
    for (final length in [null, 1]) {
      chunksRead = 0;
      expect(await readAtMost(maxBytes: 6, length: length, openRead: () => chunks(100)), isNull);
      expect(chunksRead, 4);
    }
  });
}
