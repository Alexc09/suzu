import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/settings/ai_enabled.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/smart_playlist_providers.dart';
import 'package:music_player/features/export/export_parts.dart';
import 'package:music_player/features/export/export_sources.dart';
import 'package:music_player/features/export/export_view_model.dart';
import 'package:music_player/features/export/m3u8_builder.dart';
import 'package:music_player/features/export/playlist_file_exporter.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/file_export_exception.dart';
import 'package:music_player/platform/models.dart' as platform show ExportFolder;

import '../playlists/playlist_test_kit.dart';

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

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
        // No smart playlists: working them out in an isolate takes longer than _settle.
        smartPlaylistSongsProvider.overrideWith((ref) async => const []),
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

    // The default folder has no Android access yet: Save opens the picker there first.
    expect(await container.read(provider.notifier).save(), ExportOutcome.cancelled);
    expect(exporter.pickRequests.single, ExportFolder.musicPlaylists);
    exporter.pickedFolder = _pickedPlaylists;
    expect(await container.read(provider.notifier).save(), ExportOutcome.done);
    expect(exporter.saved.single.folder, _pickedPlaylists);
    expect(
      exporter.saved.single.files.single.text,
      startsWith('#EXTM3U\n#EXTINF:183,夜の散歩\n../../Download/'),
    );
  });

  test(
    'Share after Save shares the saved file, also when Save asked for the folder first',
    () async {
      final repo = container.read(playlistRepositoryProvider);
      final id = await repo.create('Road trip');
      await repo.addSongs(id, [songIds[0]]);
      final provider = exportViewModelProvider(request(ExportOnePlaylist(id)));
      final sub = container.listen(provider, (_, _) {});
      await _settle();
      final viewModel = container.read(provider.notifier)..setTarget(ExportTarget.computer);
      final before = sub.read().files.single.text;

      // As the sheet does it: it closes before Share is pressed.
      exporter.pickedFolder = _pickedMusicRoot;
      final shareLater = viewModel.shareAfterClose();
      expect(await viewModel.save(), ExportOutcome.done);
      sub.close();
      await _settle();
      expect(await shareLater(), ExportOutcome.done);

      final saved = exporter.saved.single.files.single.text;
      expect(saved, isNot(before), reason: 'the paths start at the picked folder');
      expect(exporter.shared.single.single.text, saved);
    },
  );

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
    expect([for (final f in all.read().files) f.fileName], ['Mix.m3u8', 'mix (2).m3u8']);
    expect(all.read().songCount, 3);
    expect(all.read().isAll, isTrue);
  });

  group('smart playlists', () {
    const relaxed = SmartRule(field: SmartField.mood, op: SmartOp.isAny, values: ['relaxed']);
    SmartPlaylistSongs smart(
      int id,
      String name,
      List<int> songIds, {
      SmartSoFar? soFar,
      List<SmartRule> rules = const [],
    }) => SmartPlaylistSongs(
      playlist: SmartPlaylist(
        id: id,
        name: name,
        rules: rules,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      ),
      songIds: songIds,
      soFar: soFar,
      waitingSongCount: soFar == null ? 0 : 2,
    );

    ProviderContainer containerWith({required bool isAiOn}) => ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playlistFileExporterProvider.overrideWithValue(exporter),
        aiEnabledProvider.overrideWithValue(isAiOn),
        smartPlaylistSongsProvider.overrideWith(
          (ref) async => [
            smart(1, 'Calm evenings', [songIds[2], songIds[0]]),
            smart(2, 'Nothing yet', const []),
            smart(3, 'Relaxed', [songIds[0]], rules: const [relaxed]),
          ],
        ),
      ],
    );

    test('one smart playlist exports the songs it holds now, with the snapshot note', () async {
      final smartContainer = containerWith(isAiOn: true);
      addTearDown(smartContainer.dispose);
      final sub = smartContainer.listen(
        exportViewModelProvider(request(const ExportSmartPlaylist(1))),
        (_, _) {},
      );
      await _settle();

      final state = sub.read();
      expect(state.files.single.fileName, 'Calm evenings.m3u8');
      expect(state.songCount, 2);
      expect(state.isSnapshot, isTrue);
      expect(state.hasSnapshots, isFalse);
    });

    test('names that could not be worked out: no file rather than a wrong one', () async {
      for (final selection in const [ExportSmartPlaylist(1), ExportAllPlaylists()]) {
        final smartContainer = ProviderContainer(
          overrides: [
            databaseProvider.overrideWithValue(db),
            playlistFileExporterProvider.overrideWithValue(exporter),
            aiEnabledProvider.overrideWithValue(true),
            smartPlaylistSongsProvider.overrideWith(
              (ref) async => [
                smart(1, 'Axis', [songIds[0]], soFar: SmartSoFar.progressionsFailed),
              ],
            ),
          ],
        );
        addTearDown(smartContainer.dispose);
        final sub = smartContainer.listen(exportViewModelProvider(request(selection)), (_, _) {});
        await _settle();
        final error = sub.read().loadError;
        expect(error, isA<ExportLacksProgressions>(), reason: '$selection');
        expect(
          exportEmptyText(AppLocalizationsEn(), error),
          'Couldn\'t load the songs to export. Suzu couldn’t work out the chord progressions of 2 songs, '
          'so songs may be missing here. It tries again the next time you open the app.',
        );
      }
    });

    test('a deleted smart playlist fails to load', () async {
      final smartContainer = containerWith(isAiOn: true);
      addTearDown(smartContainer.dispose);
      final sub = smartContainer.listen(
        exportViewModelProvider(request(const ExportSmartPlaylist(99))),
        (_, _) {},
      );
      await _settle();

      expect(sub.read().loadError, isA<StateError>());
    });

    for (final isAiOn in [true, false]) {
      test('Export all ${isAiOn ? 'adds' : 'leaves out'} smart playlists with AI rules while AI '
          'is ${isAiOn ? 'on' : 'off'}', () async {
        final smartContainer = containerWith(isAiOn: isAiOn);
        addTearDown(smartContainer.dispose);
        final repo = smartContainer.read(playlistRepositoryProvider);
        final id = await repo.create('Road trip');
        await repo.addSongs(id, [songIds[1]]);
        final sub = smartContainer.listen(
          exportViewModelProvider(request(const ExportAllPlaylists())),
          (_, _) {},
        );
        await _settle();

        final state = sub.read();
        expect(
          [for (final f in state.files) f.fileName],
          ['Road trip.m3u8', 'Calm evenings.m3u8', if (isAiOn) 'Relaxed.m3u8'],
        );
        expect(state.hasSnapshots, isTrue);
        expect(state.isSnapshot, isFalse);
      });
    }
  });

  test('changing the folder; failed saves and shares report clearly', () async {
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
      platformUri: 'content://test/tree/primary%3AMusic',
    );
    expect(await viewModel.changeFolder(), ExportOutcome.done);
    expect(sub.read().folder.label, 'Music');

    exporter.failure = const FileExportException(
      FileExportFailure.folderUnavailable,
      'folder gone',
    );
    expect(await viewModel.save(), ExportOutcome.failed);
    exporter.failure = Exception('disk full');
    expect(await viewModel.share(), ExportOutcome.failed);
    expect(sub.read().isWorking, isFalse);
  });

  test('the picked folder is remembered for the next export; a failed save forgets it '
      '(R1-D03)', () async {
    final repo = container.read(playlistRepositoryProvider);
    final id = await repo.create('Road trip');
    await repo.addSongs(id, [songIds[0]]);
    final provider = exportViewModelProvider(request(ExportOnePlaylist(id)));
    var sub = container.listen(provider, (_, _) {});
    await _settle();
    exporter.pickedFolder = _pickedExports;
    expect(await container.read(provider.notifier).save(), ExportOutcome.done);
    sub.close();
    await _settle();

    // The sheet opens again: it shows the remembered folder and saves there with no picker.
    sub = container.listen(provider, (_, _) {});
    await _settle();
    expect(sub.read().folder, _pickedExports);
    expect(sub.read().previewLines, isNotEmpty);
    expect(await container.read(provider.notifier).save(), ExportOutcome.done);
    expect(exporter.pickRequests, hasLength(1));
    expect(exporter.saved.map((s) => s.folder), [_pickedExports, _pickedExports]);

    // Access to it was taken back: the save fails and the default folder comes back.
    exporter.failure = const FileExportException(
      FileExportFailure.folderUnavailable,
      'folder gone',
    );
    expect(await container.read(provider.notifier).save(), ExportOutcome.failed);
    expect(sub.read().folder, ExportFolder.musicPlaylists);
    sub.close();
    await _settle();
    sub = container.listen(provider, (_, _) {});
    await _settle();
    expect(sub.read().folder, ExportFolder.musicPlaylists);
  });

  group('the real exporter over SystemService', () {
    late FakeSystemService system;
    late SystemPlaylistFileExporter real;
    const file = PlaylistFile(fileName: 'Mix.m3u8', text: '#EXTM3U', songCount: 0);

    setUp(() {
      system = FakeSystemService();
      real = SystemPlaylistFileExporter(system);
    });

    test('a picked folder on phone storage gets its path and label', () async {
      system.folderToPick = const platform.ExportFolder(
        treeUri: 'content://test/tree/primary%3AMusic%2FExports',
        storageRoot: 'primary',
        relativePath: 'Music/Exports',
        label: 'Exports',
      );
      final folder = await real.pickFolder(initial: ExportFolder.musicPlaylists);
      expect(system.pickRequests.single, 'Music/Playlists');
      expect(folder!.absolutePath, '/storage/emulated/0/Music/Exports');
      expect(folder.label, 'Music/Exports');

      await real.saveFiles(folder, const [file]);
      expect(system.savedFilesByFolder[folder.platformUri], {'Mix.m3u8': '#EXTM3U'});
      await real.shareFiles(const [file]);
      expect(system.shares.single.single.fileName, 'Mix.m3u8');
    });

    test('a cloud folder has no path; the default folder is never written blindly', () async {
      system.folderToPick = const platform.ExportFolder(
        treeUri: 'content://cloud/tree/1',
        label: 'My Drive',
      );
      final folder = await real.pickFolder(initial: ExportFolder.musicPlaylists);
      expect(folder!.label, 'My Drive');
      expect(folder.absolutePath, isNull);
      expect(() => real.saveFiles(ExportFolder.musicPlaylists, const [file]), throwsArgumentError);
    });
  });
}

const _pickedPlaylists = ExportFolder(
  label: 'Music/Playlists',
  storageRoot: primaryStorageRoot,
  relativePath: 'Music/Playlists',
  platformUri: 'content://test/tree/primary%3AMusic%2FPlaylists',
);

const _pickedMusicRoot = ExportFolder(
  label: 'Music',
  storageRoot: primaryStorageRoot,
  relativePath: 'Music',
  platformUri: 'content://test/tree/primary%3AMusic',
);

const _pickedExports = ExportFolder(
  label: 'Music/Exports',
  storageRoot: primaryStorageRoot,
  relativePath: 'Music/Exports',
  platformUri: 'content://test/tree/primary%3AMusic%2FExports',
);
