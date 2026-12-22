import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/repositories/library_repository.dart';
import 'package:music_player/features/library_scan/library_scan_view_model.dart';
import 'package:music_player/features/tag_editor/tag_editor_providers.dart';
import 'package:music_player/features/tag_editor/tag_editor_view_model.dart';
import 'package:music_player/features/tag_editor/tag_field.dart';
import 'package:music_player/features/tag_editor/tag_save_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';

import 'tag_editor_test_kit.dart';

/// The media store. [hold] makes the next scan list the songs and then wait, so that it saves a list
/// that was made before a tag save.
class _Phone extends FakeLibraryService {
  _Phone(this.record) : super(isPermissionGranted: true);
  SongRecord record;
  Completer<void>? _goOn;
  Completer<void> _listed = Completer<void>();

  void hold() {
    _goOn = Completer<void>();
    _listed = Completer<void>();
  }

  Future<void> get listed => _listed.future;
  void goOn() => _goOn!.complete();

  @override
  Future<List<MusicFolder>> listMusicFolders() async => [
    const MusicFolder(
      path: '/storage/emulated/0/Music/Test',
      relativePath: 'Music/Test/',
      songCount: 1,
    ),
  ];

  @override
  Future<List<SongRecord>> scanSongs(List<String> folderPaths) async {
    final now = [record];
    if (_goOn case final goOn? when !_listed.isCompleted) {
      _listed.complete();
      await goOn.future;
    }
    return now;
  }
}

SongRecord _titled(String title) => SongRecord(
  mediaStoreId: 1,
  path: '/storage/emulated/0/Music/Test/song 1.mp3',
  relativePath: 'Music/Test/',
  fileName: 'song 1.mp3',
  title: title,
  artist: 'Artist A',
  album: 'Album A',
  albumArtist: 'Artist A',
  albumId: 7,
  durationMs: 200000,
  sizeBytes: 4000000,
  mimeType: 'audio/mpeg',
  dateAddedSec: 1700000000,
  dateModifiedSec: 1700000000,
);

void main() {
  test(
    'a scan that listed the songs before Edit tags or its Undo does not put the old tags back',
    () async {
      final phone = TagEditorPhone();
      addTearDown(phone.db.close);
      final library = _Phone(_titled('Old title'));
      final container = ProviderContainer(
        overrides: [
          ...phone.overrides,
          libraryServiceProvider.overrideWithValue(library),
          songRescueServiceProvider.overrideWithValue(FakeSongRescueService()),
        ],
      );
      addTearDown(container.dispose);
      final ids = await phone.seed([
        {
          'TITLE': ['Old title'],
          'ARTIST': ['Artist A'],
          'ALBUM': ['Album A'],
          'ALBUMARTIST': ['Artist A'],
        },
      ]);
      await container.read(libraryRepositoryProvider).setPickedFolders([
        const PickedFolder(path: '/storage/emulated/0/Music/Test', relativePath: 'Music/Test/'),
      ]);
      final provider = tagEditorViewModelProvider(TagEditorRequest(ids));
      container.listen(provider, (_, _) {});
      await pumpEventQueue();
      final editor = container.read(provider.notifier)..type(TagField.title, 'New title');

      Future<String> title() async =>
          (await container.read(libraryRepositoryProvider).songsByIds(ids)).single.title;

      /// Runs [save] while a scan holds a list made before it.
      Future<TagSaveOutcome?> nextToAScan(Future<TagSaveOutcome?> Function() save) async {
        library.hold();
        final scan = container.read(libraryScanProvider.notifier).scan();
        await library.listed;
        final saving = save();
        await pumpEventQueue();
        library.goOn();
        await scan;
        return saving;
      }

      final saved = await nextToAScan(editor.save) as TagSaveDone;
      expect(saved.saved, hasLength(1));
      expect(await title(), 'New title');

      library.record = _titled('New title');
      container.read(tagUndoProvider.notifier).remember(saved.undo);
      final undone =
          await nextToAScan(container.read(tagUndoProvider.notifier).undo) as TagSaveDone;
      expect(undone.saved, hasLength(1));
      expect(await title(), 'Old title');
    },
  );
}
