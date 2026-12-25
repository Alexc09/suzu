import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/song_file/song_file_sheet.dart';
import 'package:music_player/features/song_file/song_file_state.dart';
import 'package:music_player/platform/song_file_service.dart';

import '../../core/ui_test_kit.dart';
import 'song_file_kit.dart';

const _fileName = 'Paper Lanterns (Edited).mp3';

void main() {
  setUpAll(loadAppFonts);

  late List<SongFileSaved> played;
  late int closedWhileSaving;
  setUp(() {
    played = [];
    closedWhileSaving = 0;
  });

  Widget sheet({bool areEffectsOn = true}) => SongFileSheet(
    source: paperLanterns(),
    artist: 'The Kites',
    heard: heardNow,
    isInLibrary: isInMusic,
    areEffectsOn: areEffectsOn,
    onPlay: played.add,
    onClosedWhileSaving: () => closedWhileSaving++,
  );

  Finder theSheet() => find.byType(SongFileSheet);

  /// Every state after Save: how to get there, and what it says.
  final states =
      <({String name, Future<void> Function(SheetStage) reach, List<String> texts, String last})>[
        (
          name: 'saving',
          reach: (stage) async => stage.files.progress(37),
          texts: ['Saving the song file', '“$_fileName”', '37%', 'Cancel'],
          last: 'Close',
        ),
        (
          name: 'saved in the library',
          reach: (stage) async => stage.files.finish(savedBytes: 14000000),
          texts: [
            'Saved',
            '“$_fileName” is saved',
            'In Music/Suzu · 14 MB. It’s in your library now, with your other songs.',
            'Your effects are still on. Play switches them off, so you hear the file as it was saved.',
            'Done',
          ],
          last: 'Play',
        ),
        (
          name: 'no room',
          reach: (stage) async {
            stage.files.planNow = planOf(freeBytes: 3100000);
            stage.files.fail(SongFileProblem.writeFailed);
            await stage.tester.pumpAndSettle();
            await stage.tap('Try again');
          },
          texts: [
            'Not enough room',
            'The file needs about 28 MB, and your phone has 3.1 MB free. '
                'Free some room, then try again.',
            'Cancel',
          ],
          last: 'Try again',
        ),
        for (final (problem, title, message) in [
          (
            SongFileProblem.noSpace,
            'Not enough room',
            'There isn’t enough free room for the file. Free some room, then try again.',
          ),
          (
            SongFileProblem.writeFailed,
            'Couldn’t save the file',
            'Something went wrong while saving “$_fileName”. Nothing was left behind, and '
                '“Paper Lanterns” is as it was.',
          ),
          (
            SongFileProblem.folderUnavailable,
            'Couldn’t save the file',
            'Suzu can’t use that folder any more, so nothing was saved. Tap Try again, then save '
                'in Music/Suzu or choose another folder.',
          ),
          (
            SongFileProblem.songUnreadable,
            'Couldn’t save the file',
            '“Paper Lanterns” can’t be read. Check that its file is still on your phone.',
          ),
          (
            SongFileProblem.tooLarge,
            'Couldn’t save the file',
            'The new file would be too large for this storage. Choose a folder on another storage.',
          ),
        ])
          (
            name: 'failed, ${problem.name}',
            reach: (stage) async => stage.files.fail(problem),
            texts: [title, message, 'Cancel'],
            last: 'Try again',
          ),
      ];

  for (final state in states) {
    for (final variant in themeVariants) {
      testWidgets('no keyboard hides why a song can’t be saved', (tester) async {
        for (final (problem, hasKeyboard) in [
          (null, true),
          (SongFileProblem.notSupported, false),
          (SongFileProblem.tooLarge, false),
        ]) {
          final stage = SheetStage(
            tester,
            plan: planOf(extension: 'm4a', problem: problem),
          );
          await tester.pumpWidget(const SizedBox());
          await stage.show((_) => sheet());
          expect(tester.testTextInput.isVisible, hasKeyboard);
        }
      });

      testWidgets('${state.name}, ${variant.name}', (tester) async {
        final stage = SheetStage(tester);
        await stage.show(
          (_) => sheet(),
          size: variant.textScale > 1 ? narrowPhone : smallPhone,
          brightness: variant.brightness,
          textScale: variant.textScale,
        );
        await stage.tap('Save');
        await state.reach(stage);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        for (final text in [...state.texts, state.last]) {
          await expectReachable(tester, text);
        }
        await expectAccessibleTapTargets(tester);
      });
    }
  }

  testWidgets('saved outside the library: only Done, and nothing about effects', (tester) async {
    final stage = SheetStage(tester)..system.folderToPick = documents;
    await stage.show((_) => sheet());
    await stage.tap('Music/Suzu');
    await stage.tap('Save');
    stage.files.finish(savedBytes: 14000000);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'In Documents · 14 MB. Suzu doesn’t look in that folder, so it isn’t in your library. '
        'Open it with the Files app.',
      ),
      findsOneWidget,
    );
    expect(find.text('Play'), findsNothing);
    expect(find.textContaining('effects'), findsNothing);
    await stage.tap('Done');
    expect(theSheet(), findsNothing);
  });

  testWidgets('a save from before the app was opened again names its folder', (tester) async {
    final stage = SheetStage(tester);
    stage.files.running = const SongFileStatus(
      songId: 1,
      fileName: _fileName,
      percent: 80,
      isRunning: true,
      folder: documents,
    );
    await stage.show((_) => sheet());
    expect(find.text('80%'), findsOneWidget);
    stage.files.finish(savedBytes: 14000000);
    await tester.pumpAndSettle();
    expect(find.textContaining('In Documents · 14 MB.'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('Play closes the sheet and passes the file on', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => sheet(areEffectsOn: false));
    await stage.tap('Save');
    stage.files.finish(savedMediaStoreId: 900);
    await tester.pumpAndSettle();
    expect(find.textContaining('effects are still on'), findsNothing);
    await stage.tap('Play');
    expect(theSheet(), findsNothing);
    expect(played.single.mediaStoreId, 900);
    expect(closedWhileSaving, 0);
  });

  testWidgets('a song that does not say its length has a moving bar and no number', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => sheet());
    await stage.tap('Save');
    stage.files.progress(null);
    // The bar never stands still, so nothing settles.
    await tester.pump();
    expect(
      tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value,
      isNull,
    );
    expect(find.textContaining('%'), findsNothing);
    stage.files.progress(95);
    await tester.pump();
    expect(find.text('95%'), findsOneWidget);
  });

  testWidgets('the note names the equalizer when it is in the file', (tester) async {
    const heard = 'so you hear the file as it was saved.';
    for (final (areEffectsOn, note) in [
      (true, 'Your effects and equalizer are still on. Play switches them off, $heard'),
      (false, 'Your equalizer is still on. Play switches it off, $heard'),
    ]) {
      final stage = SheetStage(tester);
      await stage.show((_) => sheet(areEffectsOn: areEffectsOn));
      await tester.ensureVisible(find.text('Add your equalizer too'));
      await stage.tap('Add your equalizer too');
      await stage.tap('Save');
      stage.files.finish();
      await tester.pumpAndSettle();
      expect(find.text(note), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Cancel stops the save, says so and goes back to the form', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => sheet());
    await stage.type('Mine');
    await stage.tap('Save');
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(stage.files.cancelCount, 1);
    expect(find.text('Stopped saving “Mine.mp3”. Nothing was left behind.'), findsOneWidget);
    expect(stage.typed, 'Mine');
    await tester.pumpAndSettle();
  });

  testWidgets('Save asks for notifications, and speaks of them only when they are allowed', (
    tester,
  ) async {
    const promise =
        'You can close this or leave Suzu. It goes on, and your notifications show how far it is.';
    for (final (isAllowed, note) in [
      (true, promise),
      (false, 'You can close this or leave Suzu. It goes on.'),
    ]) {
      final stage = SheetStage(tester);
      stage.library.areNotificationsAllowed = isAllowed;
      await stage.show((_) => sheet());
      expect(stage.library.notificationRequestCount, 0);
      await stage.tap('Save');
      expect(stage.library.notificationRequestCount, 1);
      expect(find.text(note), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('Close leaves the save running; opened again, the sheet shows it', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => sheet());
    await stage.tap('Save');
    await stage.tap('Close');
    expect(theSheet(), findsNothing);
    expect(closedWhileSaving, 1);
    expect(stage.files.cancelCount, 0);
    stage.files.progress(60);
    await stage.open();
    expect(find.text('60%'), findsOneWidget);
    // Beside the sheet: it closes too, and the save goes on.
    await tester.tapAt(const Offset(180, 20));
    await tester.pumpAndSettle();
    expect(theSheet(), findsNothing);
    expect(closedWhileSaving, 2);
    expect(stage.files.cancelCount, 0);
  });

  testWidgets('Try again saves the same again', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => sheet());
    await stage.type('Mine');
    await stage.tap('Save');
    stage.files.fail(SongFileProblem.writeFailed);
    await tester.pumpAndSettle();
    await stage.tap('Try again');
    expect(stage.files.starts.map((start) => start.title), ['Mine', 'Mine']);
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('a name that Android says is taken goes back to the form', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => sheet());
    await stage.tap('Save');
    stage.files.fail(SongFileProblem.nameTaken);
    await tester.pumpAndSettle();
    await stage.tap('Use “Paper Lanterns (Edited 2)”');
    expect(stage.typed, 'Paper Lanterns (Edited 2)');
    expect(find.textContaining('Stopped saving'), findsNothing);
  });

  testWidgets('the percent is read out every quarter, the end at once', (tester) async {
    final semantics = tester.ensureSemantics();
    final stage = SheetStage(tester);
    await stage.show((_) => sheet());
    await stage.tap('Save');
    for (final (percent, spoken) in [(24, '0%'), (25, '25%'), (49, '25%'), (99, '75%')]) {
      stage.files.progress(percent);
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byType(LinearProgressIndicator)),
        isSemantics(isLiveRegion: true, value: spoken),
      );
      expect(tester.getSemantics(find.text('$percent%')), isSemantics(isLiveRegion: false));
    }
    stage.files.finish();
    await tester.pumpAndSettle();
    expect(
      find.semantics.byPredicate(
        (node) => node.flagsCollection.isLiveRegion && node.label.contains('“$_fileName” is saved'),
      ),
      findsOne,
    );
    semantics.dispose();
  });
}
