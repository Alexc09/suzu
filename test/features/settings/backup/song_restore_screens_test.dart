import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/features/settings/backup/song_restore_sheet.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../../core/ui_test_kit.dart';
import '../../../data/backup/song_restore_kit.dart';
import 'song_restore_screens_kit.dart';

const _waitTitle = 'Your songs are back. Restore your playlists too?';

void main() {
  setUpAll(loadAppFonts);

  Future<RestoreScreens> onRestorePage(
    WidgetTester tester, {
    List<String> unticked = const [],
  }) async {
    usePhoneWindow(tester);
    final screens = await RestoreScreens.create(tester, unticked: unticked);
    await screens.startApp(onRestorePage: true);
    return screens;
  }

  testWidgets('from the tap to the playlists, and Undo leaves the songs', (tester) async {
    final screens = await onRestorePage(tester, unticked: ['$root/Music/Rock']);
    await screens.pick(
      counts: const SongRestoreCounts(
        toAdd: 610,
        hereAlready: 34,
        inTheWay: 2,
        toOtherFolder: 40,
        songBytes: 4 * 1024 * 1024 * 1024,
      ),
    );
    expect(screens.hasCopy, isFalse, reason: 'opened by its address');
    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(find.text('646 songs'), findsOneWidget);
    expect(
      find.textContaining('610 are added to your phone (4.0\u00a0GB). 34 are here already.'),
      findsOneWidget,
    );
    expect(find.textContaining('2 have another file in their place'), findsOneWidget);
    expect(find.textContaining('40 go to the Music folder'), findsOneWidget);
    expect(find.textContaining('None of your music files is changed or deleted.'), findsOneWidget);
    await _picture(tester, 'confirm');

    await screens.tap('Restore');
    expect(find.text('Restore this backup?'), findsNothing);
    screens.phone.restore.step(songsDone: 212, percent: 35);
    await screens.settle();
    expect(find.text('212 of 610'), findsWidgets);
    await _picture(tester, 'running');
    await screens.expectUntouched();

    await screens.songsBack();
    expect(find.text('Backup restored'), findsOneWidget);
    await screens.expectRestored();
    expect(find.text('3 added, 0 here already'), findsOneWidget);
    expect(find.text('Left out'), findsOneWidget);
    expect(find.text('It is damaged in the backup'), findsNWidgets(3));
    expect(find.text('Show all ${onePieceLeftOut.length}'), findsOneWidget);
    expect(find.text('Folders switched on'), findsOneWidget);
    expect(find.text('You had switched this folder off. It is on again.'), findsOneWidget);
    expect(find.text('Now in the Music folder'), findsOneWidget);
    await tester.ensureVisible(find.text('Folders switched on'));
    await tester.pump();
    await _picture(tester, 'result');

    await screens.tap('Undo restore');
    expect(
      find.text('Back to how things were. The songs that were added stay on your phone.'),
      findsOneWidget,
    );
    await screens.expectUntouched();
    await screens.close();
  });

  testWidgets('leaving and coming back: the card, then one message with the result', (
    tester,
  ) async {
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.tap('Restore');
    await screens.closeTop();
    await screens.closeTop();
    expect(find.text('Home'), findsOneWidget);
    await screens.openRestorePage();
    screens.phone.restore.step(songsDone: 1, percent: 30);
    await screens.settle();
    expect(find.byType(SongRestoreSheet), findsNothing);
    expect(find.text('1 of 3'), findsOneWidget);
    await screens.closeTop();
    await screens.songsBack();
    expect(find.text('Backup restored'), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
    await screens.tap('Show');
    expect(find.text('What came back'), findsOneWidget);
    await screens.tap('Done');
    await screens.openRestorePage();
    expect(find.byType(SongRestoreSheet), findsNothing, reason: 'told once');
    await screens.close();
  });

  testWidgets('Stop: a message, the sheet goes, and nothing was replaced', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.tap('Restore');
    await screens.tap('Stop');
    expect(find.byType(SongRestoreSheet), findsNothing);
    expect(find.text('Restore stopped. Nothing was changed.'), findsOneWidget);
    await screens.expectUntouched();
    await screens.close();
  });

  for (final (end, title) in [
    (
      const SongRestoreNoRoom(addedSongs: 1, neededBytes: 1, freeBytes: 0),
      'Not enough room for the songs',
    ),
    (const SongRestoreFileGone(addedSongs: 1), 'Suzu can’t read the backup any more'),
    (const SongRestoreCutOff(addedSongs: 1), 'The restore was cut off'),
    (const SongRestoreFailed(addedSongs: 1), 'Suzu couldn’t bring back all songs'),
  ]) {
    testWidgets('the end “$title” in the sheet, and on another page as a message', (tester) async {
      final screens = await onRestorePage(tester);
      await screens.pick();
      await screens.tap('Restore');
      screens.phone.restore.end(end);
      await screens.settle();
      expect(find.text(title), findsOneWidget);
      expect(find.textContaining('1 song was added and stays on your phone.'), findsOneWidget);
      await screens.tap('OK');
      expect(find.text(title), findsNothing);
      await screens.expectUntouched();

      await screens.pick();
      await screens.tap('Restore');
      await screens.closeTop();
      await screens.closeTop();
      screens.phone.restore.end(end);
      await screens.settle();
      expect(find.widgetWithText(SnackBar, title), findsOneWidget);
      await screens.close();
    });
  }

  testWidgets('after a restart one message asks; closing the sheet keeps the playlists waiting', (
    tester,
  ) async {
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.tap('Restore');
    // The app is gone before Android tells that the songs are back.
    await tester.pumpWidget(const SizedBox());
    screens.phone.app.dispose();
    screens.phone.library.songs = [
      ...screens.phone.library.songs,
      backupPop,
      backupRock,
      movedOutside,
    ];
    screens.phone.restore.songsBack(allBack);
    await screens.startApp();
    expect(find.widgetWithText(SnackBar, _waitTitle), findsOneWidget);
    await screens.expectUntouched();
    await screens.tap('Show');
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text(_waitTitle), findsOneWidget);
    await _picture(tester, 'playlists-too');
    await screens.closeTop();
    expect(find.text(_waitTitle), findsNothing, reason: 'asked once');
    await tester.runAsync(screens.phone.expectNothingReplaced);

    await screens.openRestorePage();
    expect(find.text(_waitTitle), findsOneWidget);
    await screens.tap('Restore');
    await screens.settle(12);
    expect(find.text('Backup restored'), findsOneWidget);
    await screens.expectRestored();
    await screens.close();
  });

  testWidgets('“Not now” is final', (tester) async {
    final screens = await onRestorePage(tester);
    await tester.runAsync(screens.phone.bringSongsBack);
    await screens.startApp(onRestorePage: true);
    expect(find.text(_waitTitle), findsWidgets);
    await screens.tap('Not now');
    expect(find.text(_waitTitle), findsNothing);
    await screens.expectUntouched();
    expect(await tester.runAsync(screens.phone.restores.unfinished), isNull);
    await screens.close();
  });

  testWidgets('songs that can’t be found: Try again, then Restore anyway', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.tap('Restore');
    await screens.songsBack(areListed: false);
    expect(find.text('Suzu can’t find 3 of the restored songs yet'), findsOneWidget);
    await _picture(tester, 'not-found');
    await screens.tap('Try again');
    await screens.settle(12);
    expect(find.text('Suzu can’t find 3 of the restored songs yet'), findsOneWidget);
    await tester.runAsync(screens.phone.expectNothingReplaced);
    await screens.tap('Restore anyway');
    await screens.settle(12);
    expect(find.text('Backup restored'), findsOneWidget);
    await screens.close();
  });

  testWidgets('a full phone: the playlists wait, and Try again brings them', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.tap('Restore');
    screens.phone.settings.isFullAtRestore = true;
    await screens.songsBack();
    expect(find.text('Your songs are back. Your playlists were not changed'), findsOneWidget);
    expect(find.textContaining('Your phone may be full'), findsOneWidget);
    await tester.runAsync(screens.phone.expectNothingReplaced);
    await screens.tap('Try again');
    await screens.settle(12);
    expect(find.text('Backup restored'), findsOneWidget);
    await screens.expectRestored();
    await screens.close();
  });

  testWidgets('no room: the playlists alone can be restored', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick(
      counts: const SongRestoreCounts(
        toAdd: 3,
        neededBytes: 4 * 1024 * 1024 * 1024,
        freeBytes: 2 * 1024 * 1024 * 1024,
        hasRoom: false,
      ),
    );
    await screens.tap('Restore');
    expect(find.text('They need 4.0\u00a0GB; your phone has 2.0\u00a0GB free.'), findsOneWidget);
    await screens.expectUntouched();
    await screens.tap('Restore without songs');
    await screens.settle(12);
    expect(find.text('Backup restored'), findsOneWidget);
    expect(screens.phone.restore.started, isEmpty);
    expect(find.text('Your music files were not touched.'), findsOneWidget);
    await screens.close();
  });

  testWidgets('Android 7 to 9: the yellow card, and a restore without songs', (tester) async {
    final screens = await onRestorePage(tester);
    screens.phone.restore.canRestore = false;
    await screens.pick();
    expect(find.textContaining('This Android version doesn’t let Suzu add songs.'), findsOneWidget);
    expect(find.textContaining('Your music files are not touched.'), findsOneWidget);
    await screens.tap('Restore');
    await screens.settle(12);
    expect(find.text('Backup restored'), findsOneWidget);
    expect(screens.phone.restore.started, isEmpty);
    await screens.close();
  });

  testWidgets('without music access it asks, then opens the same backup', (tester) async {
    final screens = await onRestorePage(tester);
    screens.phone.library.isPermissionGranted = false;
    await screens.pick();
    expect(find.text('Suzu needs music access first'), findsOneWidget);
    await screens.tap('Allow access');
    expect(find.text('Restore this backup?'), findsOneWidget);
    await screens.tap('Cancel');
    expect(Directory(screens.phone.restore.cache.path).listSync(), isEmpty);
    await screens.close();
  });

  testWidgets('a small backup from the picker goes the usual way', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick(kind: PickedWithoutSongsKind.small);
    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(find.textContaining('added to your phone'), findsNothing);
    expect(find.textContaining('Your music files are not touched.'), findsOneWidget);
    await screens.tap('Restore');
    await screens.settle(12);
    expect(find.text('Backup restored'), findsOneWidget);
    expect(find.text('Left out'), findsNothing);
    await screens.close();
  });

  testWidgets('the screen reader hears the numbers and Stop', (tester) async {
    final semantics = tester.ensureSemantics();
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.tap('Restore');
    screens.phone.restore.step(songsDone: 1, percent: 30);
    await screens.settle();
    expect(find.bySemanticsLabel('1 of 3'), findsOneWidget);
    expect(
      tester.getSemantics(find.widgetWithText(PillButton, 'Stop').last),
      isSemantics(label: 'Stop', isButton: true, isEnabled: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.text('Bringing back your songs').last),
      isSemantics(isHeader: true),
    );
    await screens.close();
    semantics.dispose();
  });

  for (final (name, brightness, scale, direction, width) in [
    ('dark, 200% text', Brightness.dark, 2.0, null, 360.0),
    ('narrow', Brightness.light, 1.0, null, 320.0),
    ('right to left', Brightness.light, 1.3, TextDirection.rtl, 360.0),
  ]) {
    testWidgets('every sheet fits: $name', (tester) async {
      usePhoneWindow(tester);
      tester.view.physicalSize = Size(width, 740) * tester.view.devicePixelRatio;
      final screens = await RestoreScreens.create(tester, unticked: ['$root/Music/Rock']);
      screens
        ..brightness = brightness
        ..textScale = scale
        ..direction = direction;
      await screens.startApp(onRestorePage: true);
      await screens.pick(
        counts: const SongRestoreCounts(
          toAdd: 610,
          hereAlready: 34,
          inTheWay: 2,
          toOtherFolder: 40,
        ),
      );
      expect(tester.takeException(), isNull);
      await screens.tap('Restore');
      expect(tester.takeException(), isNull);
      await screens.songsBack(areListed: false);
      expect(find.textContaining('Suzu can’t find 3'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await screens.tap('Restore anyway');
      await screens.settle(12);
      expect(find.text('Backup restored'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await screens.close();
    });
  }
}

/// Only with RESTORE_PICTURES set to a folder: a picture of the screen, to look at.
Future<void> _picture(WidgetTester tester, String name) async {
  final folder = Platform.environment['RESTORE_PICTURES'];
  if (folder == null) return;
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('$folder/$name.png'));
}
