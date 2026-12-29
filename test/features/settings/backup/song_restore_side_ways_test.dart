import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/settings/backup/song_restore_sheet.dart';
import 'package:music_player/platform/fake_song_restore_service.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../../core/ui_test_kit.dart';
import '../../../data/backup/song_restore_kit.dart';
import '../../library_scan/scan_test_kit.dart';
import 'full_backup_kit.dart';
import 'song_restore_screens_kit.dart';

/// The ways through a restore with songs beside the usual one of `song_restore_screens_test.dart`.
void main() {
  setUpAll(loadAppFonts);

  Future<RestoreScreens> onRestorePage(
    WidgetTester tester, {
    List<String> unticked = const [],
    bool hasFolder = false,
  }) async {
    usePhoneWindow(tester);
    final screens = await RestoreScreens.create(tester, unticked: unticked);
    if (hasFolder) screens.useFolderWithBackup();
    await screens.startApp(onRestorePage: true);
    return screens;
  }

  testWidgets('a full backup in the folder’s list: up to its result, and Undo', (tester) async {
    final screens = await onRestorePage(tester, hasFolder: true);
    await screens.tapBackupInFolder();
    expect(find.text('Restore this backup?'), findsOneWidget);
    expect(find.textContaining('3 are added to your phone'), findsOneWidget);
    await screens.tap('Restore');
    expect(screens.phone.restore.started, [
      FakeSongRestoreService.addressOf(fullBackupFolderUri, fullBackupName),
    ]);
    await screens.songsBack();
    expect(find.text('Backup restored'), findsOneWidget);
    await screens.expectRestored();
    await screens.tap('Undo restore');
    expect(
      find.text('Back to how things were. The songs that were added stay on your phone.'),
      findsOneWidget,
    );
    await screens.expectUntouched();
    await screens.close();
  });

  testWidgets('a backup with songs in a cloud app: save it to the phone first', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick(kind: PickedWithoutSongsKind.notSeekable, hasSongs: true);
    expect(find.text('Save this file to your phone first'), findsOneWidget);
    expect(find.text('Restore this backup?'), findsNothing);
    expect(screens.hasCopy, isFalse, reason: 'the copy is deleted');
    await screens.tap('OK');
    expect(find.text('Save this file to your phone first'), findsNothing);
    await screens.expectUntouched();
    await screens.close();
  });

  testWidgets('while a full backup is being made the restore does not start', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.startFullBackup();
    await screens.tap('Restore');
    await screens.settle();
    expect(
      find.text('A backup or restore is still running. Try again when it is done.'),
      findsOneWidget,
    );
    expect(find.byType(SongRestoreSheet), findsNothing);
    expect(find.text('Bringing back your songs'), findsNothing);
    expect(screens.phone.restore.started, isEmpty);
    await screens.expectUntouched();
    await screens.close();
  });

  testWidgets('music access is gone when the songs are back, then allowed', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.tap('Restore');
    final library = screens.phone.library
      ..isPermissionGranted = false
      ..grantsPermissionOnRequest = false;
    await screens.songsBack();
    expect(find.text('Your songs are back. Your playlists were not changed'), findsOneWidget);
    expect(find.textContaining('Allow music access to go on.'), findsOneWidget);
    await screens.tap('Allow access');
    expect(
      find.text('Your songs are back. Your playlists were not changed'),
      findsOneWidget,
      reason: 'the user said no',
    );
    await tester.runAsync(screens.phone.expectNothingReplaced);
    library.grantsPermissionOnRequest = true;
    await screens.tap('Allow access');
    await screens.settle(12);
    expect(find.text('Backup restored'), findsOneWidget);
    await screens.expectRestored();
    await screens.close();
  });

  for (final isBackupPage in [true, false]) {
    final page = isBackupPage ? 'Backup' : 'Restore';
    testWidgets('Stop in the card on the $page page', (tester) async {
      final screens = await onRestorePage(tester);
      await screens.pick();
      await screens.tap('Restore');
      await screens.closeTop();
      if (isBackupPage) {
        await screens.closeTop();
        await screens.openBackupPage();
      }
      expect(find.byType(SongRestoreSheet), findsNothing);
      expect(find.text('Bringing back your songs'), findsOneWidget);
      await screens.tap('Stop');
      expect(find.text('Bringing back your songs'), findsNothing);
      expect(find.text('Restore stopped. Nothing was changed.'), findsOneWidget);
      await screens.expectUntouched();
      await screens.close();
    });
  }

  testWidgets('songs in a hidden folder and in one that stays switched off are told', (
    tester,
  ) async {
    final screens = await onRestorePage(tester, unticked: ['$root/Music/Rock']);
    await screens.pick();
    await screens.tap('Restore');
    final ringtone = songRecord(3, folder: 'Ringtones/');
    await screens.songsBack(
      songs: [
        placed(backupPop, backupPop),
        placed(backupRock, backupRock, isNew: false),
        placed(backupOutside, ringtone),
      ],
    );
    expect(find.text('Backup restored'), findsOneWidget);
    expect(find.textContaining('1 song is on your phone, but not in your library'), findsOneWidget);
    expect(find.textContaining('1 song is in a folder that you switched off'), findsOneWidget);
    expect(find.text('Folders switched on'), findsNothing);
    await screens.close();
  });

  testWidgets('the screen reader hears each new title of the sheet once', (tester) async {
    final screens = await onRestorePage(tester);
    await screens.pick();
    await screens.tap('Restore');
    tester.takeAnnouncements();
    screens.phone.restore.step(songsDone: 1, percent: 30);
    await screens.settle();
    expect(tester.takeAnnouncements(), isEmpty, reason: 'only the number changed');
    await screens.songsBack();
    expect(tester.takeAnnouncements().map((said) => said.message), [
      'Restoring your playlists…',
      'Backup restored',
    ]);
    await screens.close();
  });

  for (final isBackupPage in [true, false]) {
    final page = isBackupPage ? 'Backup' : 'Restore';
    for (final isEndOnly in [true, false]) {
      final what = isEndOnly ? 'an end' : 'playlists that wait';
      testWidgets('on the $page page, $what of an earlier restore while another backup is asked '
          'about: told once, when that sheet closes', (tester) async {
        final title = isEndOnly
            ? 'Suzu can’t read the backup any more'
            : 'Your songs are back. Restore your playlists too?';
        usePhoneWindow(tester);
        final screens = await RestoreScreens.create(tester);
        screens.useFolderWithBackup();
        await screens.startApp();
        await (isBackupPage ? screens.openBackupPage() : screens.openRestorePage());
        await screens.tapBackupInFolder();
        expect(find.text('Restore this backup?'), findsOneWidget);

        await screens.startEarlierRestore();
        if (isEndOnly) {
          screens.phone.restore.end(const SongRestoreFileGone(addedSongs: 1));
          await screens.settle();
        } else {
          await screens.songsBack();
        }
        expect(find.text(title), findsNothing);
        expect(find.text('Restore this backup?'), findsOneWidget);

        await screens.tap('Cancel');
        await screens.settle();
        expect(find.text('Restore this backup?'), findsNothing);
        expect(find.text(title), findsOneWidget);
        expect(find.byType(SnackBar), isBackupPage ? findsOneWidget : findsNothing);
        if (isBackupPage) await screens.tap('Show');
        expect(find.byType(SongRestoreSheet), findsOneWidget);
        await screens.closeTop();
        await screens.settle();
        expect(find.text(title), findsNothing, reason: 'told once');
        await screens.expectUntouched();
        await screens.close();
      });
    }
  }
}
