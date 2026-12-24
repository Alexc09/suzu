import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_file_service.dart';

void main() {
  test('without a phone service the provider fails loudly', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      () => container.read(songFileServiceProvider),
      throwsA(predicate((error) => '$error'.contains('no phone service yet'))),
    );
  });

  test('a plan has room when the storage does not say how much is free', () {
    SongFilePlan plan(int? free) =>
        SongFilePlan(extension: 'mp3', expectedBytes: 5, neededBytes: 10, freeBytes: free);
    expect([plan(null).hasRoom, plan(10).hasRoom, plan(9).hasRoom], [true, true, false]);
  });
}
