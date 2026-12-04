import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/export/export_sources.dart';
import 'package:music_player/features/export/export_view_model.dart';
import 'package:music_player/features/export/m3u8_builder.dart';
import 'package:music_player/features/export/playlist_file_exporter.dart';

import '../playlists/playlist_test_kit.dart';

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  late AppDatabase db;
  late List<int> songIds;
  late FakePlaylistFileExporter exporter;
  late ProviderContainer container;

  setUp(() async {
    (db, songIds) = await seededDatabase();
    exporter = FakePlaylistFileExporter();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playlistFileExporterProvider.overrideWithValue(exporter),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  ExportRequest request(ExportSelection selection) =>
      ExportRequest(selection: selection, fallbackFileName: 'Playlist');

  test('one playlist: file, preview, target switch and save', () async {
    final repo = container.read(playlistRepositoryProvider);
    final id = await repo.create('Road trip');
    await repo.addSongs(id, [songIds[3], songIds[0], songIds[1]]);
    final provider = exportViewModelProvider(request(ExportOnePlaylist(id)));
    final sub = container.listen(provider, (_, _) {});
    await _settle();

    final state = sub.read();
    expect(state.isLoading, isFalse);
    expect(state.files.single.fileName, 'Road trip.m3u8');
    expect(state.songCount, 3);
    expect(state.songsAfterPreview, 1);
    expect(state.previewLines, [
      '#EXTM3U',
      '#EXTINF:183,夜の散歩',
      '/storage/emulated/0/Download/song 4.mp3',
      '#EXTINF:180,Made-Up Band - Paper Lanterns',
      '/storage/emulated/0/Music/Test/song 1.mp3',
    ]);

    container.read(provider.notifier).setTarget(ExportTarget.computer);
    expect(sub.read().previewLines[2], '../../Download/song 4.mp3');

    expect(await container.read(provider.notifier).save(), ExportOutcome.done);
    expect(exporter.saved.single.folder, ExportFolder.musicPlaylists);
    expect(
      exporter.saved.single.files.single.text,
      startsWith('#EXTM3U\n#EXTINF:183,夜の散歩\n../../Download/'),
    );
  });

  test('Favourites and export all (empty playlists left out)', () async {
    final favourites = container.read(favouritesRepositoryProvider);
    await favourites.addFavourite(songIds[0]);
    final fav = container.listen(
      exportViewModelProvider(request(const ExportFavourites('Favourites'))),
      (_, _) {},
    );
    final repo = container.read(playlistRepositoryProvider);
    final a = await repo.create('Mix');
    final b = await repo.create('mix?');
    await repo.create('Empty');
    await repo.addSongs(a, [songIds[0]]);
    await repo.addSongs(b, [songIds[1], songIds[2]]);
    final all = container.listen(
      exportViewModelProvider(request(const ExportAllPlaylists())),
      (_, _) {},
    );
    await _settle();

    expect(fav.read().files.single.fileName, 'Favourites.m3u8');
    expect(
      [for (final f in all.read().files) f.fileName],
      ['Mix.m3u8', 'mix (2).m3u8'],
    );
    expect(all.read().songCount, 3);
    expect(all.read().isAll, isTrue);
  });

  test(
    'changing the folder, and the missing platform side, report clearly',
    () async {
      final repo = container.read(playlistRepositoryProvider);
      final id = await repo.create('Road trip');
      await repo.addSongs(id, [songIds[0]]);
      final provider = exportViewModelProvider(request(ExportOnePlaylist(id)));
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      final viewModel = container.read(provider.notifier);

      expect(await viewModel.changeFolder(), ExportOutcome.cancelled);
      exporter.pickedFolder = const ExportFolder(
        label: 'Music',
        storageRoot: primaryStorageRoot,
        relativePath: 'Music',
      );
      expect(await viewModel.changeFolder(), ExportOutcome.done);
      expect(sub.read().folder.label, 'Music');

      exporter.failure = const ExportUnavailableException('saveFiles');
      expect(await viewModel.save(), ExportOutcome.unavailable);
      exporter.failure = Exception('disk full');
      expect(await viewModel.share(), ExportOutcome.failed);
      expect(sub.read().isWorking, isFalse);
    },
  );

  test('the default exporter says it is not available yet', () {
    expect(
      const UnavailablePlaylistFileExporter().saveFiles(
        ExportFolder.musicPlaylists,
        const [],
      ),
      throwsA(isA<ExportUnavailableException>()),
    );
  });
}
