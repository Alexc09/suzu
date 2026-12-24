import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/tag_editor/tag_draft.dart';
import 'package:music_player/features/tag_editor/tag_edit_plan.dart';
import 'package:music_player/features/tag_editor/tag_editor_providers.dart';
import 'package:music_player/features/tag_editor/tag_editor_seams.dart';
import 'package:music_player/features/tag_editor/tag_editor_view_model.dart';
import 'package:music_player/features/tag_editor/tag_field.dart';
import 'package:music_player/features/tag_editor/tag_save_service.dart';
import 'package:music_player/platform/backup_folder_service.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/tag_editor_service.dart';

import '../../data/test_kit.dart';
import 'tag_editor_test_kit.dart';

void main() {
  late TagEditorPhone phone;
  late FakeLibraryService library;
  late ProviderContainer container;

  setUp(() {
    phone = TagEditorPhone();
    library = FakeLibraryService();
    container = ProviderContainer(
      overrides: [...phone.overrides, libraryServiceProvider.overrideWithValue(library)],
    );
  });
  tearDown(() async {
    container.dispose();
    await phone.db.close();
  });

  /// Opens the editor for [ids] and waits until the files are read.
  Future<TagEditorViewModel> open(List<int> ids) async {
    final provider = tagEditorViewModelProvider(TagEditorRequest(ids));
    container.listen(provider, (_, _) {});
    await pumpEventQueue();
    expect(container.read(provider).isLoading, isFalse);
    return container.read(provider.notifier);
  }

  TagEditorState stateOf(List<int> ids) =>
      container.read(tagEditorViewModelProvider(TagEditorRequest(ids)));

  test('the editor shows the file values, not the database ones', () async {
    final ids = await phone.seed([
      {
        'TITLE': ['File title'],
        'ARTIST': ['Alpha', 'Beta'],
      },
    ]);
    phone.files.files[1]!['TITLE'] = ['Changed on disk'];
    await open(ids);
    final logic = stateOf(ids).logic;
    expect(logic.textOf(TagField.title), 'Changed on disk');
    expect(logic.shownNames(TagField.artist), ['Alpha', 'Beta']);
    expect(stateOf(ids).backupFolderLabel, 'Backups');
  });

  test('save backs up the old tags first, then asks once, writes, and updates the rows', () async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
        'ALBUM': ['Old album'],
        'DATE': ['2016-05-01'],
      },
      {
        'TITLE': ['Two'],
        'ALBUM': ['Old album'],
        'TRACKNUMBER': ['2/9'],
      },
    ]);
    final editor = await open(ids);
    editor.type(TagField.album, 'New album');
    editor.type(TagField.year, '2017');
    final progress = <(int, int)?>[];
    container.listen(
      tagEditorViewModelProvider(TagEditorRequest(ids)).select((s) => s.savingProgress),
      (_, next) => progress.add(next),
    );

    final outcome = await editor.save() as TagSaveDone;

    expect(outcome.saved, hasLength(2));
    expect(outcome.failed, isEmpty);
    expect(outcome.backupFileName, 'tags-2026-12-06-0930.zip');
    expect(phone.files.calls, [
      'read 1,2',
      'access 1,2',
      'write 1 {ALBUM: [New album], DATE: [2017]}',
      'write 2 {ALBUM: [New album], DATE: [2017]}',
    ]);
    expect(progress, [(0, 2), (1, 2), (2, 2), null]);
    final backup = phone.backupNamed('tags-2026-12-06-0930.zip');
    expect(backup.songs.map((s) => s.tags), [
      {
        'TITLE': ['One'],
        'ALBUM': ['Old album'],
        'DATE': ['2016-05-01'],
      },
      {
        'TITLE': ['Two'],
        'ALBUM': ['Old album'],
        'TRACKNUMBER': ['2/9'],
      },
    ]);
    expect(backup.songs.first.path, '/storage/emulated/0/Music/Test/song 1.mp3');

    final rows = await container.read(libraryRepositoryProvider).songsByIds(ids);
    expect(
      [for (final r in rows) (r.album, r.year, r.trackNumber)],
      [('New album', 2017, null), ('New album', 2017, 2)],
    );
    expect(phone.files.files[1]!['DATE'], ['2017']);
  });

  test('a new track number keeps the disc of the song, also after Undo', () async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
        'TRACKNUMBER': ['3/12'],
      },
    ]);
    final library = container.read(libraryRepositoryProvider);
    await library.updateSongRows({ids.single: const SongsCompanion(trackNumber: Value(2003))});
    Future<int?> saved() async => (await library.songsByIds(ids)).single.trackNumber;
    final editor = await open(ids);
    editor.type(TagField.trackNumber, '5');
    final outcome = await editor.save() as TagSaveDone;
    expect(await saved(), 2005);
    await container.read(tagSaveServiceProvider).save(outcome.undo);
    expect(await saved(), 2003);
  });

  test('no backup folder, or one that fails: nothing is written', () async {
    final noFolder = TagEditorPhone(hasBackupFolder: false);
    final other = ProviderContainer(overrides: noFolder.overrides);
    addTearDown(() async {
      other.dispose();
      await noFolder.db.close();
    });
    final ids = await noFolder.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    final provider = tagEditorViewModelProvider(TagEditorRequest(ids));
    other.listen(provider, (_, _) {});
    await pumpEventQueue();
    other.read(provider.notifier).type(TagField.title, 'New');
    final outcome = await other.read(provider.notifier).save();
    expect(outcome, isA<TagSaveNeedsBackupFolder>());
    expect((outcome as TagSaveNeedsBackupFolder).isFolderUnavailable, isFalse);
    expect(noFolder.files.calls, ['read 1']);

    final ids2 = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    final editor = await open(ids2);
    editor.type(TagField.title, 'New');
    phone.backupFolder.nextWriteFailure = const BackupFolderException(
      BackupFolderFailure.writeFailed,
      'full',
    );
    final failed = await editor.save();
    expect((failed as TagSaveNeedsBackupFolder).isFolderUnavailable, isTrue);
    expect(phone.files.calls, ['read 1']);
    expect(phone.files.files[1]!['TITLE'], ['One']);
  });

  test('the queue shows the new tags of the songs saved, not of one that failed', () async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
      {
        'TITLE': ['Two'],
      },
    ]);
    phone.files.nextWriteProblems[2] = TagFileProblem.writeFailed;
    final shown = <int, String>{};
    late final ProviderContainer withPlayer;
    withPlayer = ProviderContainer(
      overrides: [
        ...phone.overrides,
        tagEditorSeamsProvider.overrideWithValue(
          TagEditorSeams(
            showNewTags: (songIds) async {
              for (final row
                  in await withPlayer.read(libraryRepositoryProvider).songsByIds(songIds)) {
                shown[row.id] = row.artist;
              }
            },
          ),
        ),
      ],
    );
    addTearDown(withPlayer.dispose);
    final provider = tagEditorViewModelProvider(TagEditorRequest(ids));
    withPlayer.listen(provider, (_, _) {});
    await pumpEventQueue();
    final editor = withPlayer.read(provider.notifier)..type(TagField.artist, 'New Band');
    await editor.save();
    expect(shown, {ids[0]: 'New Band'});
  });

  test('a taken backup name gets -2', () async {
    phone.backupFolder.addFile(TagEditorPhone.backupFolderUri, 'tags-2026-12-06-0930.zip', [1]);
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    final editor = await open(ids);
    editor.type(TagField.title, 'New');
    expect((await editor.save() as TagSaveDone).backupFileName, 'tags-2026-12-06-0930-2.zip');
  });

  test(
    'a partial save: unreadable, refused and failing files are left; Undo covers the saved',
    () async {
      final ids = await phone.seed([
        {
          'ALBUM': ['A'],
        },
        {
          'ALBUM': ['A'],
        },
        {
          'ALBUM': ['A'],
        },
      ]);
      phone.files.readProblems[2] = TagFileProblem.unsupportedFileType;
      phone.files.nextWriteProblems[3] = TagFileProblem.verifyFailed;
      final editor = await open(ids);
      expect(stateOf(ids).songs[1].readProblem, TagFileProblem.unsupportedFileType);
      editor.type(TagField.album, 'B');

      final outcome = await editor.save() as TagSaveDone;
      expect([for (final c in outcome.saved) c.song.mediaStoreId], [1]);
      expect(
        [for (final f in outcome.failed) (f.change.song.mediaStoreId, f.problem)],
        [(2, TagFileProblem.unsupportedFileType), (3, TagFileProblem.verifyFailed)],
      );
      // The backup holds only the songs that were about to change.
      expect(phone.backupNamed(outcome.backupFileName!).songs.map((s) => s.mediaStoreId), [1, 3]);
      expect(phone.files.calls, contains('access 1,3'));

      final undo = await container.read(tagUndoProvider.notifier).undo() as TagSaveDone;
      expect(undo.saved.single.song.mediaStoreId, 1);
      expect(phone.files.files[1]!['ALBUM'], ['A']);
      final rows = await container.read(libraryRepositoryProvider).songsByIds(ids);
      expect(rows.first.album, 'A');
      expect(await container.read(tagUndoProvider.notifier).undo(), isNull);
    },
  );

  test(
    'a song that breaks off with an error: the others are saved, shown and can be undone',
    () async {
      final ids = await phone.seed([
        for (var i = 0; i < 3; i++)
          {
            'GENRE': ['Old'],
          },
      ]);
      phone.files.throwingWrites.add(2);
      final editor = await open(ids);
      editor.type(TagField.genre, 'New');
      final outcome = await editor.save() as TagSaveDone;
      expect([for (final change in outcome.saved) change.song.mediaStoreId], [1, 3]);
      expect(outcome.failed.single.problem, TagFileProblem.writeFailed);
      final rows = await container.read(libraryRepositoryProvider).songsByIds(ids);
      expect({for (final row in rows) row.mediaStoreId: row.genre}, containsPair(3, 'New'));
      await container.read(tagUndoProvider.notifier).undo();
      expect([for (final tags in phone.files.files.values) tags['GENRE']], everyElement(['Old']));
    },
  );

  test('a player that can’t show the new tags does not lose the Undo', () async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    final other = ProviderContainer(
      overrides: [
        ...phone.overrides,
        tagEditorSeamsProvider.overrideWithValue(
          TagEditorSeams(showNewTags: (_) async => throw Exception('no player')),
        ),
      ],
    );
    addTearDown(other.dispose);
    final provider = tagEditorViewModelProvider(TagEditorRequest(ids));
    other.listen(provider, (_, _) {});
    await pumpEventQueue();
    other.read(provider.notifier).type(TagField.title, 'Two');
    expect((await other.read(provider.notifier).save() as TagSaveDone).undo, hasLength(1));
    expect(other.read(tagUndoProvider), hasLength(1));
  });

  test('an Undo that failed, as a whole or for one song, can be tried again', () async {
    final ids = await phone.seed([
      for (var i = 0; i < 2; i++)
        {
          'TITLE': ['Old'],
        },
    ]);
    final editor = await open(ids);
    editor.type(TagField.title, 'New');
    await editor.save();
    final undo = container.read(tagUndoProvider.notifier);
    List<Object?> titles() => [for (final tags in phone.files.files.values) tags['TITLE']!.single];

    phone.backupFolder.nextWriteFailure = const BackupFolderException(
      BackupFolderFailure.folderUnavailable,
      'gone',
    );
    expect(await undo.undo(), isA<TagSaveNeedsBackupFolder>());
    expect(titles(), ['New', 'New']);

    phone.files.nextWriteProblems[2] = TagFileProblem.writeFailed;
    expect((await undo.undo() as TagSaveDone).saved, hasLength(1));
    expect(titles(), ['Old', 'New']);

    expect((await undo.undo() as TagSaveDone).saved, hasLength(1));
    expect(titles(), ['Old', 'Old']);
    expect(await undo.undo(), isNull);
  });

  test('the user says no to the access prompt: every file is left as it was', () async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    phone.files.allowsAccess = false;
    final editor = await open(ids);
    editor.type(TagField.title, 'New');
    final outcome = await editor.save() as TagSaveDone;
    expect(outcome.saved, isEmpty);
    expect(outcome.failed.single.problem, TagFileProblem.accessDenied);
    expect(phone.files.files[1]!['TITLE'], ['One']);
    expect(container.read(tagUndoProvider), isEmpty);
  });

  test('removing a tag and splitting artists reach the file and the row', () async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
        'ARTIST': ['Alpha & Beta'],
        'GENRE': ['Rock'],
      },
    ]);
    final editor = await open(ids);
    editor.split(TagField.artist);
    editor.type(TagField.genre, '');
    expect(stateOf(ids).draft, isNot(const TagDraft()));
    await editor.save();
    expect(phone.files.files[1], {
      'TITLE': ['One'],
      'ARTIST': ['Alpha', 'Beta'],
    });
    final row = (await container.read(libraryRepositoryProvider).songsByIds(ids)).single;
    expect((row.artist, row.genre), ('Alpha, Beta', null));
  });

  group('cover and lyrics', () {
    final oldFront = FilePicture(bytes: Uint8List.fromList([1, 2, 3]), mimeType: 'image/jpeg');
    final oldBack = FilePicture(
      bytes: Uint8List.fromList([4, 5]),
      mimeType: 'image/png',
      pictureType: 'Back Cover',
      description: 'back',
    );
    final picked = FilePicture(bytes: Uint8List.fromList([9, 9, 9, 9]), mimeType: 'image/png');

    test('a new cover replaces every picture; Undo puts the old bytes back exactly', () async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
        },
        {
          'TITLE': ['Two'],
        },
      ]);
      phone.files.pictures[1] = [oldFront, oldBack];
      phone.files.nextPickedImage = picked;
      final viewModel = await open(ids);
      expect(stateOf(ids).logic.coverSongCount, 1);
      await viewModel.pickCover();
      final plan = stateOf(ids).logic.plan();
      expect(plan.changes, hasLength(2));
      expect(plan.lines.single.kind, TagChangeKind.newCover);
      expect(plan.lines.single.songCount, 2);

      final outcome = await viewModel.save() as TagSaveDone;
      expect(outcome.saved, hasLength(2));
      expect(phone.files.pictures[1], [picked]);
      expect(phone.files.pictures[2], [picked]);

      await container.read(tagUndoProvider.notifier).undo();
      expect(phone.files.pictures[1], [oldFront, oldBack]);
      expect(phone.files.pictures[2], isEmpty);
    });

    test(
      'the other songs of the album show a new cover outside the app too; after Undo as well',
      () async {
        final ids = await seedSongs(phone.db, [
          scannedSong(1),
          scannedSong(2),
          scannedSong(3, album: 'Album B'),
        ]);
        for (final id in [1, 2, 3]) {
          phone.files.addFile(id, {
            'TITLE': ['Song $id'],
          });
        }
        phone.files.nextPickedImage = picked;
        final editor = await open([ids.first]);
        editor.type(TagField.title, 'New title');
        await editor.save();
        expect(library.changedCovers, isEmpty, reason: 'only the title changed');

        await editor.pickCover();
        await editor.save();
        expect(library.changedCovers, [
          [2],
        ]);
        await container.read(tagUndoProvider.notifier).undo();
        expect(library.changedCovers, [
          [2],
          [2],
        ]);
      },
    );

    test('the tag backup keeps each song’s covers, even when only a tag changes', () async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
        },
        {
          'TITLE': ['Two'],
        },
      ]);
      phone.files.pictures[1] = [oldFront, oldBack];
      final viewModel = await open(ids);
      viewModel.type(TagField.album, 'New album');

      final outcome = await viewModel.save() as TagSaveDone;

      final backup = phone.backupNamed(outcome.backupFileName!);
      expect(backup.songs.map((s) => s.pictures), [
        [oldFront, oldBack],
        <FilePicture>[],
      ]);
      expect(phone.files.pictures[1], [oldFront, oldBack], reason: 'the file keeps its covers');
    });

    test('Remove changes only the songs that have a cover', () async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
        },
        {
          'TITLE': ['Two'],
        },
      ]);
      phone.files.pictures[2] = [oldFront];
      final viewModel = await open(ids);
      viewModel.removeCover();
      final plan = stateOf(ids).logic.plan();
      expect([for (final change in plan.changes) change.song.mediaStoreId], [2]);
      expect(plan.lines.single.kind, TagChangeKind.coverRemoved);
      await viewModel.save();
      expect(phone.files.pictures[2], isEmpty);
      viewModel.keepCover();
      expect(stateOf(ids).logic.plan().changes, isEmpty);
    });

    test('a song whose pictures can’t be read for Undo is not changed', () async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
        },
      ]);
      phone.files.pictures[1] = [oldFront];
      phone.files.unreadablePictures.add(1);
      phone.files.nextPickedImage = picked;
      final viewModel = await open(ids);
      await viewModel.pickCover();
      final outcome = await viewModel.save() as TagSaveDone;
      expect(outcome.saved, isEmpty);
      expect(outcome.failed.single.problem, TagFileProblem.readFailed);
      expect(phone.files.pictures[1], [oldFront]);
      expect(phone.files.calls.where((call) => call.startsWith('write')), isEmpty);
    });

    test('pictures that can’t be backed up: that song is not changed, the next one is', () async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
        },
        {
          'TITLE': ['Two'],
        },
      ]);
      phone.files.pictures[1] = [oldFront];
      phone.files.pictures[2] = [oldBack];
      phone.files.unreadablePictures.add(1);
      final viewModel = await open(ids);
      viewModel.type(TagField.album, 'New album');

      final outcome = await viewModel.save() as TagSaveDone;

      expect(outcome.failed.single.change.song.mediaStoreId, 1);
      expect(outcome.failed.single.problem, TagFileProblem.readFailed);
      expect(outcome.saved.single.song.mediaStoreId, 2);
      expect(phone.files.files[1], {
        'TITLE': ['One'],
      });
      final backup = phone.backupNamed(outcome.backupFileName!);
      expect([for (final song in backup.songs) song.mediaStoreId], [2]);
      expect(backup.songs.single.pictures, [oldBack]);
    });

    test('no song’s pictures can be backed up: no question, no backup, no write', () async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
        },
      ]);
      phone.files.pictures[1] = [oldFront];
      phone.files.unreadablePictures.add(1);
      final viewModel = await open(ids);
      viewModel.type(TagField.album, 'New album');

      final outcome = await viewModel.save() as TagSaveDone;

      expect(outcome.saved, isEmpty);
      expect(outcome.undo, isEmpty);
      expect(outcome.failed.single.problem, TagFileProblem.readFailed);
      expect(outcome.backupFileName, isNull);
      expect(phone.backupFolder.filesByFolder[TagEditorPhone.backupFolderUri] ?? {}, isEmpty);
      expect(phone.files.calls, ['read 1', 'read pictures 1']);
    });

    test('picking nothing keeps the cover choice', () async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
        },
      ]);
      final viewModel = await open(ids);
      await viewModel.pickCover();
      expect(stateOf(ids).draft.cover, isNull);
    });

    test('lyrics are saved as LYRICS; clearing them removes the tag', () async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
          'LYRICS': ['Old line\r\nSecond'],
        },
      ]);
      final viewModel = await open(ids);
      expect(stateOf(ids).logic.textOf(TagField.lyrics), 'Old line\nSecond');
      viewModel.type(TagField.lyrics, 'New one\nNew two\nNew three');
      final line = stateOf(ids).logic.plan().lines.single;
      expect(line.field, TagField.lyrics);
      await viewModel.save();
      expect(phone.files.files[1]!['LYRICS'], ['New one\nNew two\nNew three']);
      expect(phone.backupNamed('tags-2026-12-06-0930.zip').songs.single.tags['LYRICS'], [
        'Old line\r\nSecond',
      ]);
      viewModel.type(TagField.lyrics, '');
      expect(stateOf(ids).logic.plan().lines.single.kind, TagChangeKind.removed);
    });
  });
}
