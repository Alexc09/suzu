import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/song_file_service.dart';

void main() {
  test('a plan has room when the storage does not say how much is free', () {
    SongFilePlan plan(int? free) =>
        SongFilePlan(extension: 'mp3', expectedBytes: 5, neededBytes: 10, freeBytes: free);
    expect([plan(null).hasRoom, plan(10).hasRoom, plan(9).hasRoom], [true, true, false]);
  });
}
