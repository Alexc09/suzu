import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/song_file/song_file_seam.dart';
import 'package:music_player/features/song_file/song_file_name.dart';
import 'package:music_player/features/song_file/song_file_state.dart';
import 'package:music_player/features/song_file/song_file_view_model.dart';
import 'package:music_player/platform/fake_song_file_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_file_service.dart';

const live = ExportFolder(
  treeUri: 'tree:live',
  storageRoot: 'primary',
  relativePath: 'Music/Live',
  label: 'Live',
);
const documents = ExportFolder(
  treeUri: 'tree:documents',
  storageRoot: 'primary',
  relativePath: 'Documents',
  label: 'Documents',
);
const needsAFolder = SongFilePlan(
  extension: 'mp3',
  expectedBytes: 1,
  neededBytes: 2,
  problem: SongFileProblem.folderUnavailable,
);

SongFileSource sourceOf({int songId = 1, bool isEqualizerOn = true}) => SongFileSource(
  mediaStoreId: songId + 100,
  songId: songId,
  title: 'Paper Lanterns',
  editedWord: 'Edited',
  isEqualizerOn: isEqualizerOn,
);

/// The sheet, open for [source].
class Sheet {
  Sheet(this.container, this.source) {
    _listener = container.listen(songFileViewModelProvider(source), (_, _) {});
  }

  final ProviderContainer container;
  final SongFileSource source;
  late final ProviderSubscription<SongFileState> _listener;

  SongFileState get state => _listener.read();
  SongFilePhase get phase => state.phase;
  SongFileViewModel get model => container.read(songFileViewModelProvider(source).notifier);

  Future<void> close() async {
    _listener.close();
    await pumpEventQueue();
  }
}

void main() {
  late FakeSongFileService files;
  late FakeSystemService system;
  late ProviderContainer container;

  setUp(() {
    files = FakeSongFileService();
    system = FakeSystemService();
    container = ProviderContainer(
      overrides: [
        songFileServiceProvider.overrideWithValue(files),
        systemServiceProvider.overrideWithValue(system),
      ],
    );
    addTearDown(files.dispose);
    addTearDown(container.dispose);
  });

  Future<Sheet> open([SongFileSource? source]) async {
    final sheet = Sheet(container, source ?? sourceOf());
    await pumpEventQueue();
    return sheet;
  }

  Future<void> pick(Sheet sheet, ExportFolder? folder) async {
    system.folderToPick = folder;
    await sheet.model.pickFolder();
    await pumpEventQueue();
  }

  group('the form', () {
    test('starts in Music/Suzu with a free name, the size and the room', () async {
      files.files[null] = ['Paper Lanterns (Edited).mp3'];
      final sheet = await open();
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.folderLabel, 'Music/Suzu');
      expect(sheet.state.fileName, 'Paper Lanterns (Edited 2).mp3');
      expect(sheet.state.plan!.expectedBytes, 10000000);
      expect(sheet.state.plan!.freeBytes, 1000000000);
      expect(sheet.state.withEqualizer, isFalse);
      expect(sheet.state.nameProblem, isNull);
    });

    test('has a name at once, also before the folder was read', () {
      final sheet = Sheet(container, sourceOf());
      expect(sheet.state.name, 'Paper Lanterns (Edited)');
      expect(sheet.state.plan, isNull);
    });

    test('a name typed before the folder was read stays', () async {
      files.holdNames[null] = Completer();
      final sheet = await open();
      sheet.model.typeName('Mine');
      files.holdNames[null]!.complete();
      await pumpEventQueue();
      expect(sheet.state.fileName, 'Mine.mp3');
    });

    test('a typed name is on one line, and its problem shows at once', () async {
      final sheet = await open();
      sheet.model.typeName('one\ntwo');
      expect(sheet.state.name, 'one two');
      sheet.model.typeName('one/two');
      expect(sheet.state.shownNameProblem, isA<ForbiddenSignsInSongFileName>());
    });

    test('an empty name is a problem only after Save', () async {
      final sheet = await open();
      sheet.model.typeName(' ');
      expect(sheet.state.shownNameProblem, isNull);
      await sheet.model.save();
      expect(sheet.state.shownNameProblem, isA<EmptySongFileName>());
      expect(files.starts, isEmpty);
      sheet.model.typeName('');
      expect(sheet.state.shownNameProblem, isNull);
    });

    test('a taken name can be changed to the free one', () async {
      files.files[null] = ['Mine.mp3'];
      final sheet = await open();
      sheet.model.typeName('mine');
      expect(sheet.state.shownNameProblem, isA<SongFileNameTaken>());
      await sheet.model.save();
      expect(files.starts, isEmpty);
      sheet.model.useFreeName();
      expect(sheet.state.name, 'mine 2');
      expect(sheet.state.nameProblem, isNull);
    });

    test('the equalizer can be added only when it is on', () async {
      final on = await open();
      on.model.setWithEqualizer(true);
      expect(on.state.withEqualizer, isTrue);
      final off = await open(sourceOf(songId: 2, isEqualizerOn: false));
      off.model.setWithEqualizer(true);
      expect(off.state.canAddEqualizer, isFalse);
      expect(off.state.withEqualizer, isFalse);
    });
  });

  group('another folder', () {
    test('changes a name the app filled in, both ways', () async {
      files.files['tree:live'] = ['paper lanterns (edited).mp3'];
      final sheet = await open();
      await pick(sheet, live);
      expect(system.pickRequests, ['Music/Suzu']);
      expect(sheet.state.folderLabel, 'Music/Live');
      expect(sheet.state.name, 'Paper Lanterns (Edited 2)');
      await pick(sheet, documents);
      expect(system.pickRequests.last, 'Music/Live');
      expect(sheet.state.name, 'Paper Lanterns (Edited)');
    });

    test('leaves a typed name, and says when it is taken there', () async {
      files.files['tree:live'] = ['Mine.mp3'];
      final sheet = await open();
      sheet.model.typeName('Mine');
      await pick(sheet, live);
      expect(sheet.state.name, 'Mine');
      expect(sheet.state.shownNameProblem, isA<SongFileNameTaken>());
    });

    test('changes a name that was typed back to the filled-in one', () async {
      files.files['tree:live'] = ['Paper Lanterns (Edited).mp3'];
      final sheet = await open();
      sheet.model.typeName('Mine');
      sheet.model.typeName('Paper Lanterns (Edited)');
      await pick(sheet, live);
      expect(sheet.state.name, 'Paper Lanterns (Edited 2)');
    });

    test('is not taken when the picker is closed', () async {
      final sheet = await open();
      await pick(sheet, null);
      expect(sheet.state.folder, isNull);
    });

    test('drops a late answer for the folder that was left', () async {
      files.files['tree:live'] = ['Paper Lanterns (Edited).mp3'];
      files.holdNames['tree:live'] = Completer();
      final sheet = await open();
      await pick(sheet, live);
      await pick(sheet, documents);
      files.holdNames['tree:live']!.complete();
      await pumpEventQueue();
      expect(sheet.state.folder, documents);
      expect(sheet.state.name, 'Paper Lanterns (Edited)');
      expect(sheet.state.taken.contains('Paper Lanterns (Edited).mp3'), isFalse);
    });

    test('drops a late error for the folder that was left', () async {
      files.goneFolders.add('tree:live');
      files.holdNames['tree:live'] = Completer();
      final sheet = await open();
      await pick(sheet, live);
      await pick(sheet, documents);
      files.holdNames['tree:live']!.complete();
      await pumpEventQueue();
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.folder, documents);
    });

    test('is in the library when Suzu looks there', () async {
      final sheet = await open();
      bool isIn(ExportFolder? folder, List<String> places) =>
          sheet.state.copyWith(folder: () => folder).isInLibrary(places);
      const sdCard = ExportFolder(
        treeUri: 'tree:sd',
        storageRoot: '1A2B-3C4D',
        relativePath: 'Music',
        label: 'Music',
      );
      const cloud = ExportFolder(treeUri: 'tree:cloud', label: 'My drive');
      expect(isIn(null, ['Music/']), isTrue);
      expect(isIn(null, ['Download/']), isFalse);
      expect(isIn(live, ['Music/']), isTrue);
      expect(isIn(documents, ['Music/']), isFalse);
      expect(isIn(documents, ['documents/']), isTrue);
      expect(isIn(sdCard, ['Music/']), isFalse);
      expect(isIn(cloud, ['Music/']), isFalse);
      expect(sheet.state.copyWith(folder: () => cloud).folderLabel, 'My drive');
    });
  });

  group('saving', () {
    test('asks for what the form says, shows the percent, then the file', () async {
      final sheet = await open();
      await pick(sheet, live);
      sheet.model.typeName(' Mine ');
      sheet.model.setWithEqualizer(true);
      await sheet.model.save();
      final request = files.starts.single;
      expect(
        (request.mediaStoreId, request.songId, request.title, request.nameWithoutExtension),
        (101, 1, 'Mine', 'Mine'),
      );
      expect((request.treeUri, request.withEqualizer), ('tree:live', true));
      files.progress(37);
      final saving = sheet.phase as SongFileSaving;
      expect((saving.fileName, saving.percent), ('Mine.mp3', 37));
      files.finish();
      final saved = sheet.phase as SongFileSaved;
      expect((saved.fileName, saved.bytes, saved.mediaStoreId), ('Mine.mp3', 9000000, 900));
      expect(saved.isFolderKnown, isTrue);
      expect(sheet.state.folder, live);
    });

    test('says whether the equalizer is in the file', () async {
      for (final withEqualizer in [true, false]) {
        final sheet = await open();
        sheet.model.setWithEqualizer(withEqualizer);
        await sheet.model.save();
        files.finish();
        expect((sheet.phase as SongFileSaved).hasEqualizer, withEqualizer);
        await sheet.close();
      }
    });

    test('is not called saved before the library has looked for the file', () async {
      final search = Completer<void>();
      final app = ProviderContainer(
        overrides: [
          songFileServiceProvider.overrideWithValue(files),
          systemServiceProvider.overrideWithValue(system),
          findSavedSongFileProvider.overrideWithValue(() => search.future),
        ],
      );
      addTearDown(app.dispose);
      final sheet = Sheet(app, sourceOf());
      await pumpEventQueue();
      await sheet.model.save();
      files.finish();
      await pumpEventQueue();
      expect(sheet.phase, isA<SongFileSaving>());
      await sheet.model.cancel();
      expect(files.cancelCount, 0, reason: 'the file is there already');
      search.completeError(StateError('no scan'));
      await pumpEventQueue();
      expect(sheet.phase, isA<SongFileSaved>());
    });

    test('a file that the media store does not know is saved too', () async {
      final sheet = await open();
      await sheet.model.save();
      files.finish(savedMediaStoreId: null);
      expect((sheet.phase as SongFileSaved).mediaStoreId, isNull);
    });

    test('waits for the names of the folder', () async {
      files.files[null] = ['Mine.mp3'];
      files.holdNames[null] = Completer();
      final sheet = await open();
      sheet.model.typeName('Mine');
      final save = sheet.model.save();
      await pumpEventQueue();
      expect(files.starts, isEmpty);
      files.holdNames[null]!.complete();
      await save;
      expect(files.starts, isEmpty);
      expect(sheet.state.shownNameProblem, isA<SongFileNameTaken>());
    });

    test('two taps on Save start one save', () async {
      final sheet = await open();
      await Future.wait([sheet.model.save(), sheet.model.save()]);
      await sheet.model.save();
      expect(files.starts, hasLength(1));
    });

    test('nothing in the form changes while it runs', () async {
      final sheet = await open();
      await sheet.model.save();
      sheet.model.typeName('Other');
      sheet.model.setWithEqualizer(true);
      await pick(sheet, live);
      expect(sheet.state.name, 'Paper Lanterns (Edited)');
      expect(sheet.state.withEqualizer, isFalse);
      expect(system.pickRequests, isEmpty);
    });

    test('Cancel goes back to the form, and a new save works', () async {
      final sheet = await open();
      sheet.model.typeName('Mine');
      await sheet.model.save();
      files.progress(20);
      await sheet.model.cancel();
      expect(files.cancelCount, 1);
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.name, 'Mine');
      await sheet.model.save();
      files.progress(5);
      expect((sheet.phase as SongFileSaving).percent, 5);
    });

    test('Cancel before the save has started stops it once it has', () async {
      files.holdStart = Completer();
      final sheet = await open();
      final save = sheet.model.save();
      await pumpEventQueue();
      await sheet.model.cancel();
      expect(files.cancelCount, 0);
      files.holdStart!.complete();
      await save;
      expect(files.cancelCount, 1);
      expect(files.running, isNull);
      expect(sheet.phase, isA<SongFileForm>());
    });

    test('Cancel holds also when the sheet is closed before the save has started', () async {
      files.holdStart = Completer();
      final sheet = await open();
      unawaited(sheet.model.save());
      await pumpEventQueue();
      await sheet.model.cancel();
      await sheet.close();
      files.holdStart!.complete();
      await pumpEventQueue();
      expect(files.running, isNull);
      expect(files.cancelCount, 1);
    });

    test('one save at a time: another song waits until it can', () async {
      final first = await open();
      await first.model.save();
      final second = await open(sourceOf(songId: 2));
      expect(second.state.otherSave!.fileName, 'Paper Lanterns (Edited).mp3');
      await second.model.save();
      expect(second.phase, isA<SongFileForm>());
      expect(files.starts, hasLength(1));
      files.finish();
      expect(second.state.otherSave, isNull);
      await second.model.save();
      expect(files.starts, hasLength(2));
    });

    test('a refused start shows which save is running', () async {
      final sheet = await open();
      files.running = const SongFileStatus(
        songId: 7,
        fileName: 'Other.mp3',
        percent: 3,
        isRunning: true,
      );
      await sheet.model.save();
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.otherSave!.fileName, 'Other.mp3');
    });

    test('Android 9 picks a folder first', () async {
      files.plans[null] = needsAFolder;
      final sheet = await open();
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.needsFolder, isTrue);
      await sheet.model.save();
      expect(files.starts, isEmpty);
      expect(sheet.phase, isA<SongFileForm>());
      system.folderToPick = live;
      await sheet.model.save();
      expect(files.starts.single.treeUri, 'tree:live');
    });
  });

  group('closing the sheet', () {
    test('does not stop the save; opened again it shows it, with what was asked for', () async {
      var sheet = await open();
      await pick(sheet, live);
      sheet.model.typeName('Mine');
      await sheet.model.save();
      files.progress(40);
      await sheet.close();
      expect(files.cancelCount, 0);

      sheet = await open();
      expect((sheet.phase as SongFileSaving).percent, 40);
      expect(sheet.state.folder, live);
      files.fail(SongFileProblem.writeFailed);
      expect((sheet.phase as SongFileFailed).triesAgainAtOnce, isTrue);
      await sheet.model.tryAgain();
      expect(files.starts, hasLength(2));
      expect(files.starts.last.treeUri, 'tree:live');
      expect(files.starts.last.nameWithoutExtension, 'Mine');
    });

    test('a new sheet after the save has ended starts from the beginning', () async {
      var sheet = await open();
      await pick(sheet, live);
      await sheet.model.save();
      await sheet.close();
      files.finish();
      sheet = await open();
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.folder, isNull);
    });

    test('a save from before the app was opened again says itself where it goes', () async {
      files.running = const SongFileStatus(
        songId: 1,
        fileName: 'Mine.mp3',
        percent: 60,
        isRunning: true,
        folder: live,
        hasEqualizer: true,
      );
      final sheet = await open();
      expect((sheet.phase as SongFileSaving).fileName, 'Mine.mp3');
      expect((sheet.state.folder, sheet.state.name), (live, 'Mine'));
      expect(sheet.state.withEqualizer, isTrue);
      files.fail(SongFileProblem.writeFailed);
      expect((sheet.phase as SongFileFailed).triesAgainAtOnce, isTrue);
      await sheet.model.tryAgain();
      files.finish();
      expect((sheet.phase as SongFileSaved).isFolderKnown, isTrue);
      expect(files.starts.single.treeUri, 'tree:live');
    });

    test('says that the end was seen, so a finished file is not kept for nothing', () async {
      final sheet = await open();
      await sheet.model.save();
      files.fail(SongFileProblem.noSpace);
      expect(files.closedCount, 0);
      await sheet.close();
      expect(files.closedCount, 1);
    });

    test('leaves the end of another song’s save alone', () async {
      final sheet = await open();
      files.endWhileClosed(
        const SongFileStatus(
          songId: 2,
          fileName: 'Other.mp3',
          percent: null,
          isRunning: false,
          problem: SongFileProblem.writeFailed,
        ),
      );
      await files.status();
      await sheet.close();
      expect(files.closedCount, 0);
    });

    test(
      'after cancelling such a save the form works, also when its folder was not read',
      () async {
        files.running = const SongFileStatus(
          songId: 1,
          fileName: 'Mine.mp3',
          percent: 60,
          isRunning: true,
        );
        files.goneFolders.add(null);
        final sheet = await open();
        expect(sheet.phase, isA<SongFileSaving>());
        files.goneFolders.clear();
        await sheet.model.cancel();
        await sheet.model.save();
        expect(files.starts, hasLength(1));
      },
    );

    test('a late "it runs" does not bring back a save that has ended', () async {
      files
        ..running = const SongFileStatus(
          songId: 1,
          fileName: 'Mine.mp3',
          percent: 99,
          isRunning: true,
        )
        ..holdStatus = Completer();
      final sheet = await open();
      files.finish();
      files.holdStatus!.complete();
      await pumpEventQueue();
      expect(sheet.phase, isA<SongFileSaved>());
      expect((sheet.phase as SongFileSaved).fileName, 'Mine.mp3');
    });
  });

  group('could not save', () {
    for (final problem in [
      SongFileProblem.noSpace,
      SongFileProblem.songUnreadable,
      SongFileProblem.notSupported,
      SongFileProblem.writeFailed,
    ]) {
      test('${problem.name}: Try again saves the same again', () async {
        final sheet = await open();
        sheet.model.typeName('Mine');
        await sheet.model.save();
        files.fail(problem);
        final failed = sheet.phase as SongFileFailed;
        expect((failed.problem, failed.fileName), (problem, 'Mine.mp3'));
        await sheet.model.tryAgain();
        expect(files.starts.last.nameWithoutExtension, 'Mine');
        expect(files.starts, hasLength(2));
        files.finish();
        expect(sheet.phase, isA<SongFileSaved>());
      });
    }

    test('too large: Try again goes to the form, for a folder on another storage', () async {
      final sheet = await open();
      sheet.model.typeName('Mine');
      await sheet.model.save();
      files.fail(SongFileProblem.tooLarge);
      await sheet.model.tryAgain();
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.name, 'Mine');
      expect(files.starts, hasLength(1));
    });

    test('too little room stops before the save; Try again measures it again', () async {
      final enough = files.planNow;
      files.planNow = const SongFilePlan(
        extension: 'mp3',
        expectedBytes: 10,
        neededBytes: 20,
        freeBytes: 19,
      );
      final sheet = await open();
      await sheet.model.save();
      expect((sheet.phase as SongFileFailed).problem, SongFileProblem.noSpace);
      await sheet.model.tryAgain();
      expect(sheet.phase, isA<SongFileFailed>());
      expect(files.starts, isEmpty);
      files.planNow = enough;
      await sheet.model.tryAgain();
      expect(files.starts, hasLength(1));
    });

    test('a start that throws', () async {
      files.startError = StateError('made up');
      final sheet = await open();
      await sheet.model.save();
      expect((sheet.phase as SongFileFailed).problem, SongFileProblem.writeFailed);
      files.startError = const SongFileException(SongFileProblem.songUnreadable);
      await sheet.model.tryAgain();
      expect((sheet.phase as SongFileFailed).problem, SongFileProblem.songUnreadable);
    });

    test('a name that is taken after all goes back to the name', () async {
      final sheet = await open();
      await sheet.model.save();
      files.fail(SongFileProblem.nameTaken);
      expect(sheet.phase, isA<SongFileForm>());
      final problem = sheet.state.shownNameProblem as SongFileNameTaken;
      expect(problem.freeName, 'Paper Lanterns (Edited 2)');
    });

    test('a folder that is gone: back to Music/Suzu, and Try again shows the form', () async {
      files.files[null] = ['Paper Lanterns (Edited).mp3'];
      final sheet = await open();
      await pick(sheet, live);
      await sheet.model.save();
      files.fail(SongFileProblem.folderUnavailable);
      await pumpEventQueue();
      expect((sheet.phase as SongFileFailed).triesAgainAtOnce, isFalse);
      expect(sheet.state.folder, isNull);
      await sheet.model.tryAgain();
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.name, 'Paper Lanterns (Edited 2)');
      expect(files.starts, hasLength(1));
    });

    test('a picked folder that can not be read', () async {
      files.goneFolders.add('tree:live');
      final sheet = await open();
      await pick(sheet, live);
      expect((sheet.phase as SongFileFailed).problem, SongFileProblem.folderUnavailable);
      expect(sheet.state.folder, isNull);
      expect(sheet.state.plan, isNotNull);
    });

    test('Music/Suzu that can not be read is read again', () async {
      files.goneFolders.add(null);
      final sheet = await open();
      expect(sheet.phase, isA<SongFileFailed>());
      files.goneFolders.clear();
      await sheet.model.tryAgain();
      expect(sheet.phase, isA<SongFileForm>());
      expect(sheet.state.plan, isNotNull);
    });
  });
}
