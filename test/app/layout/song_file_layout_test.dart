import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/features/song_file/song_file_sheet.dart';
import 'package:music_player/features/song_file/song_file_state.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_file_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_file_service.dart';

import '../../core/ui_test_kit.dart';
import '../../features/song_file/song_file_kit.dart' show heardNow, live, planOf;
import 'tools_layout_kit.dart';

/// "Save as a song file" holds its words in every language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  const taken = 'Made-up lanterns (Edited)';

  Future<ToolsStage> openSheet(
    WidgetTester tester,
    FakeSongFileService files, {
    bool isEqualizerOn = true,
    SongFileFolderCheck isInLibrary = _everywhere,
  }) async {
    addTearDown(files.dispose);
    final stage = ToolsStage(tester);
    await stage.show(
      [
        songFileServiceProvider.overrideWithValue(files),
        systemServiceProvider.overrideWithValue(FakeSystemService()),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
      ],
      (context) => showAppBottomSheet<void>(
        context: context,
        builder: (_) => SongFileSheet(
          source: SongFileSource(
            mediaStoreId: 101,
            songId: 1,
            title: 'Made-up lanterns',
            editedWord: 'Edited',
            isEqualizerOn: isEqualizerOn,
          ),
          artist: 'Test Artist',
          heard: heardNow,
          isInLibrary: isInLibrary,
          areEffectsOn: true,
          onPlay: (_) {},
          onClosedWhileSaving: () {},
        ),
      ),
    );
    return stage;
  }

  testWidgets('the form, saving and saved', (tester) async {
    final files = FakeSongFileService(planNow: planOf());
    final stage = await openSheet(tester, files);
    await stage.check('Song file form');
    await stage.tap(find.text('Save'));
    files.progress(37);
    await stage.settle();
    await stage.check('Song file saving');
    files.finish(savedBytes: 14000000);
    await stage.settle();
    await stage.check('Song file saved');
    stage.expectNoFaults();
  });

  testWidgets('the name and the folder', (tester) async {
    final files = FakeSongFileService(
      planNow: planOf(extension: 'flac', kbps: null),
      files: {
        null: ['$taken.flac'],
      },
    );
    final stage = await openSheet(
      tester,
      files,
      isEqualizerOn: false,
      isInLibrary: (_) => false,
    );
    await stage.type(find.byType(TextField), taken);
    await stage.check('Song file name taken');
    for (final (name, page) in [
      ('AC/DC: live', 'signs'),
      ('.hidden', 'dot'),
      ('a' * 121, 'long'),
      ('灯' * 90, 'bytes'),
      ('', 'empty'),
    ]) {
      await stage.type(find.byType(TextField), name);
      if (name.isEmpty) await stage.tap(find.text('Save'));
      await stage.check('Song file name $page');
    }
    stage.expectNoFaults();
  });

  testWidgets('songs that can’t be saved', (tester) async {
    for (final (page, plan) in [
      ('kind', planOf(extension: 'wma', problem: SongFileProblem.notSupported)),
      ('song', planOf(problem: SongFileProblem.notSupported)),
      ('too long', planOf(extension: 'm4a', problem: SongFileProblem.tooLarge)),
      ('no folder', planOf(problem: SongFileProblem.folderUnavailable)),
    ]) {
      final stage = await openSheet(tester, FakeSongFileService(planNow: plan));
      await stage.check('Song file refused, $page');
      stage.expectNoFaults();
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a save that failed', (tester) async {
    final files = FakeSongFileService(planNow: planOf());
    final stage = await openSheet(tester, files);
    for (final problem in [
      SongFileProblem.writeFailed,
      SongFileProblem.folderUnavailable,
      SongFileProblem.songUnreadable,
      SongFileProblem.tooLarge,
      SongFileProblem.noSpace,
    ]) {
      await stage.tap(find.text('Save'));
      files.fail(problem);
      await stage.settle();
      await stage.check('Song file failed, ${problem.name}');
      await stage.tap(find.text('Try again'));
      if (files.running != null) {
        await files.cancel();
        await stage.settle();
      }
    }
    stage.expectNoFaults();
  });
}

bool _everywhere(Object? folder) => folder == null || folder == live;
