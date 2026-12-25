import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/trim_song/trim_selection.dart';
import 'package:music_player/features/trim_song/trim_song_seams.dart';
import 'package:music_player/features/trim_song/trim_view_model.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_trim_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/trim_service.dart';

import '../../data/test_kit.dart';

/// Granting access to the file brings the app back to the front, which starts a scan. That scan
/// must not see the cut file before the song's row has the new length: it would take it for
/// another song and drop its tags.
void main() {
  test('a scan waits until a trim is saved in the library', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final songId = (await seedSongs(db, [scannedSong(1, durationMs: 200000)])).single;
    final files = FakeTrimService(
      files: {1: const TrimFileInfo(fileType: 'mp3', isSupported: true, durationMs: 200000)},
    )..trimGate = Completer<void>();
    final steps = <String>[];
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        trimServiceProvider.overrideWithValue(files),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        trimSongSeamsProvider.overrideWithValue(
          TrimSongSeams(afterTrim: (_, _) async => steps.add('row has the new length')),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(trimSongViewModelProvider(songId), (_, _) {});
    final viewModel = container.read(trimSongViewModelProvider(songId).notifier);
    await pumpEventQueue();
    viewModel.dragEdge(TrimEdge.start, 50000);

    final save = viewModel.save();
    await pumpEventQueue();
    expect(files.trims, hasLength(1));
    final scan = container
        .read(libraryRepositoryProvider)
        .oneAtATime(() async => steps.add('scan'));
    await pumpEventQueue();
    files.trimGate!.complete();
    await Future.wait([save, scan]);
    expect(steps, ['row has the new length', 'scan']);
  });

  test('a cut file counts as cut, also when the library could not be changed', () async {
    final db = inMemoryDatabase();
    addTearDown(db.close);
    final songId = (await seedSongs(db, [scannedSong(1, durationMs: 200000)])).single;
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        trimServiceProvider.overrideWithValue(
          FakeTrimService(
            files: {1: const TrimFileInfo(fileType: 'mp3', isSupported: true, durationMs: 200000)},
          ),
        ),
        playerServiceProvider.overrideWithValue(FakePlayerService()),
        trimSongSeamsProvider.overrideWithValue(
          TrimSongSeams(afterTrim: (_, _) async => throw const FileSystemException('full')),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(trimSongViewModelProvider(songId), (_, _) {});
    final viewModel = container.read(trimSongViewModelProvider(songId).notifier);
    await pumpEventQueue();
    viewModel.dragEdge(TrimEdge.start, 50000);

    final result = await viewModel.save();
    expect(result?.outcome.isSaved, isTrue);
    final notes = await container.read(unfinishedTrimsStoreProvider).read();
    expect(notes, hasLength(1), reason: 'the next scan needs it');
  });
}
