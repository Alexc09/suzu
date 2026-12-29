import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../../core/ui_test_kit.dart';
import '../../../data/backup/song_restore_kit.dart';
import 'song_restore_screens_kit.dart';

const int _gigabyte = 1024 * 1024 * 1024;

/// Every sheet of a restore with songs holds its words, also the largest.
void main() {
  setUpAll(loadAppFonts);

  for (final (name, brightness, scale, direction, width) in [
    ('dark, 200% text', Brightness.dark, 2.0, null, 360.0),
    ('narrow', Brightness.light, 1.0, null, 320.0),
    ('narrow, 200% text', Brightness.light, 2.0, null, 320.0),
    ('right to left', Brightness.light, 1.3, TextDirection.rtl, 360.0),
  ]) {
    Future<RestoreScreens> onRestorePage(
      WidgetTester tester, {
      List<String> unticked = const [],
    }) async {
      usePhoneWindow(tester);
      tester.view.physicalSize = Size(width, 740) * tester.view.devicePixelRatio;
      final screens = await RestoreScreens.create(tester, unticked: unticked);
      screens
        ..brightness = brightness
        ..textScale = scale
        ..direction = direction;
      await screens.startApp(onRestorePage: true);
      return screens;
    }

    testWidgets('$name: from the question to the result', (tester) async {
      final screens = await onRestorePage(tester, unticked: ['$root/Music/Rock']);
      await screens.pick(
        counts: const SongRestoreCounts(
          toAdd: 610,
          hereAlready: 34,
          inTheWay: 2,
          toOtherFolder: 40,
        ),
      );
      _expectFits(tester, 'Restore this backup?');
      await screens.tap('Restore');
      _expectFits(tester, 'Bringing back your songs');
      await screens.songsBack(areListed: false);
      _expectFits(tester, 'Suzu can’t find 3 of the restored songs yet');
      await screens.tap('Restore anyway');
      await screens.settle(12);
      _expectFits(tester, 'Backup restored');
      await screens.close();
    });

    testWidgets('$name: what can come before the songs', (tester) async {
      final screens = await onRestorePage(tester);
      await screens.pick(kind: PickedWithoutSongsKind.notSeekable, hasSongs: true);
      _expectFits(tester, 'Save this file to your phone first');
      await screens.tap('OK');

      screens.phone.library.isPermissionGranted = false;
      await screens.pick(
        counts: const SongRestoreCounts(
          toAdd: 610,
          neededBytes: 4 * _gigabyte,
          freeBytes: 2 * _gigabyte,
          hasRoom: false,
        ),
      );
      _expectFits(tester, 'Suzu needs music access first');
      await screens.tap('Allow access');
      await screens.tap('Restore');
      _expectFits(tester, 'Not enough room for the songs');
      await screens.close();
    });

    testWidgets('$name: every end without all songs', (tester) async {
      final screens = await onRestorePage(tester);
      for (final (end, title) in [
        (
          const SongRestoreNoRoom(addedSongs: 610, neededBytes: 1, freeBytes: 0),
          'Not enough room for the songs',
        ),
        (const SongRestoreFileGone(addedSongs: 610), 'Suzu can’t read the backup any more'),
        (const SongRestoreCutOff(addedSongs: 610), 'The restore was cut off'),
        (const SongRestoreFailed(addedSongs: 610), 'Suzu couldn’t bring back all songs'),
      ]) {
        await screens.pick();
        await screens.tap('Restore');
        screens.phone.restore.end(end);
        await screens.settle();
        _expectFits(tester, title);
        await screens.tap('OK');
      }
      await screens.close();
    });

    testWidgets('$name: playlists that wait, and that could not be restored', (tester) async {
      final screens = await onRestorePage(tester);
      await tester.runAsync(screens.phone.bringSongsBack);
      await screens.startApp(onRestorePage: true);
      _expectFits(tester, 'Your songs are back. Restore your playlists too?');
      screens.phone.library.isPermissionGranted = false;
      await screens.tap('Restore');
      await screens.settle(12);
      _expectFits(tester, 'Your songs are back. Your playlists were not changed');
      expect(find.text('Allow access'), findsOneWidget);
      await screens.close();
    });
  }
}

/// The sheet [title] shows, nothing overflows, and no words on it are cut off.
void _expectFits(WidgetTester tester, String title) {
  expect(tester.takeException(), isNull, reason: title);
  expect(find.text(title), findsWidgets);
  final sheet = find.byType(BottomSheet).last;
  expect(sheet, findsOneWidget);
  final cut = [
    for (final paragraph in tester.renderObjectList<RenderParagraph>(
      find.descendant(of: sheet, matching: find.byType(RichText)),
    ))
      if (paragraph.didExceedMaxLines) paragraph.text.toPlainText(),
  ];
  expect(cut, isEmpty, reason: 'cut off in “$title”');
}
