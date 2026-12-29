import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/features/settings/backup/backup_page.dart';
import 'package:music_player/features/settings/backup/backup_wording.dart';
import 'package:music_player/features/settings/backup/full_backup_widgets.dart';
import 'package:music_player/features/settings/backup/restore_page.dart';
import 'package:music_player/platform/fake_song_restore_service.dart';
import 'package:music_player/platform/full_backup_service.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../../core/ui_test_kit.dart';
import 'full_backup_kit.dart';

const _running = FullBackupRunning(
  folder: backupsFolder,
  songCount: 646,
  songsDone: 287,
  percent: 44,
);

final String _newBackupAddress = FakeSongRestoreService.addressOf(
  fullBackupFolderUri,
  fullBackupName,
);

void main() {
  setUpAll(loadAppFonts);

  /// Opens the Backup page of [phone]; the same [container] stands for the same run of the app.
  Future<void> open(
    WidgetTester tester,
    FullBackupPhone phone, {
    ProviderContainer? container,
    Widget page = const BackupPage(),
    Brightness brightness = Brightness.light,
    double textScale = 1,
    TextDirection? textDirection,
    Size size = phoneSize,
  }) async {
    usePhoneWindow(tester, size: size);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container ?? phone.container(),
        child: themedApp(
          page,
          brightness: brightness,
          textScale: textScale,
          textDirection: textDirection,
          disableAnimations: true,
        ),
      ),
    );
    await settleBackup(tester);
  }

  Future<FullBackupPhone> phoneWithSongs(
    WidgetTester tester, {
    bool isOn = false,
    bool hasFolder = true,
    FullBackupState? job,
  }) async {
    final phone = FullBackupPhone(isOn: isOn, hasFolder: hasFolder, job: job);
    await tester.runAsync(phone.addSongs);
    return phone;
  }

  /// Scrolls the page, or the sheet over it, from its top until [finder] shows.
  Future<void> show(WidgetTester tester, Finder finder) async {
    if (finder.hitTestable().evaluate().isNotEmpty) return;
    final list = find.byType(Scrollable).last;
    tester.state<ScrollableState>(list).position.jumpTo(0);
    await tester.pump();
    await tester.scrollUntilVisible(finder, 150, scrollable: list);
    await tester.pump(const Duration(milliseconds: 300));
    // In the middle: the page's bar lies over its top.
    await Scrollable.ensureVisible(tester.element(finder.last), alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await show(tester, find.text(text));
    await tester.tap(find.text(text).last);
    await settleBackup(tester);
  }

  test('sizes are in GB from 1 GB on', () {
    final l10n = AppLocalizationsEn();
    expect(backupSize(l10n, gigabyte - 1024 * 1024), '1023.0\u00a0MB');
    expect(backupSize(l10n, gigabyte), '1.0\u00a0GB');
    expect(backupSize(l10n, (4.2 * gigabyte).round()), '4.2\u00a0GB');
  });

  testWidgets('the switch turns "Back up now" into a backup with songs, with Stop', (tester) async {
    final phone = await phoneWithSongs(tester);
    await open(tester, phone);
    await show(tester, find.text('Your music files are not copied. They stay where they are.'));
    await tapText(tester, 'Include your songs');
    expect(find.textContaining('Your songs and their lyrics files (.lrc) are copied into the backup.'), findsOneWidget);
    // As a user does: on to the end of the page.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await settleBackup(tester);
    await tester.tap(find.text('Back up now'));
    await settleBackup(tester);
    expect(phone.jobs.started.single.request.songs, hasLength(3));
    expect(await phone.folder.listFiles(fullBackupFolderUri), hasLength(1));

    phone.jobs.step(songsDone: 1, percent: 30);
    await settleBackup(tester);
    expect(find.text('Backing up your songs'), findsOneWidget);
    expect(find.text('1 of 3 songs · 30%. You can close the app.'), findsOneWidget);
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.3);
    await show(tester, find.text('Backing up…'));
    expect(
      tester.widget<PillButton>(find.widgetWithText(PillButton, 'Backing up…')).onPressed,
      isNull,
    );

    await tapText(tester, 'Stop');
    expect(find.text('Backup stopped. Nothing was saved.'), findsOneWidget);
    expect(find.text('Backing up your songs'), findsNothing);
    expect(await untoldEnd(tester, phone), isNull, reason: 'told, so forgotten');
    await closeBackupApp(tester);
  });

  testWidgets('no progress shows before the room is checked, only the busy button', (tester) async {
    final phone = await phoneWithSongs(tester, isOn: true);
    phone.jobs.isPreparingFirst = true;
    await open(tester, phone);
    await tapText(tester, 'Back up now');
    expect(phone.jobs.started, hasLength(1));
    expect(find.text('Backing up your songs'), findsNothing);
    expect(
      tester.widget<PillButton>(find.widgetWithText(PillButton, 'Backing up…')).onPressed,
      isNull,
    );
    phone.jobs.end((folder) => FullBackupNoRoom(folder: folder, neededBytes: 9));
    await settleBackup(tester);
    expect(find.text('Not enough room'), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('without a folder it asks for one first', (tester) async {
    final phone = await phoneWithSongs(tester, isOn: true, hasFolder: false);
    await open(tester, phone);
    await tapText(tester, 'Back up now');
    expect(phone.jobs.started, hasLength(1));
    await closeBackupApp(tester);
  });

  testWidgets('a full phone says that the switch was not saved', (tester) async {
    final phone = await phoneWithSongs(tester);
    await open(tester, phone);
    phone.settings.isFull = phone.storage.isFull = true;
    await tapText(tester, 'Include your songs');
    expect(find.byType(SnackBar), findsOneWidget);
    await show(tester, find.textContaining('Your music files are not copied.'));
    await closeBackupApp(tester);
  });

  testWidgets('a running backup shows again after the page was closed, and after a restart', (
    tester,
  ) async {
    final phone = await phoneWithSongs(tester, isOn: true, job: _running);
    final container = phone.container();
    await open(tester, phone, container: container);
    expect(find.textContaining('287 of 646 songs'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    phone.jobs.step(songsDone: 300, percent: 50);
    await open(tester, phone, container: container);
    expect(find.textContaining('300 of 646 songs'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, phone);
    expect(find.textContaining('300 of 646 songs'), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('saved: the message, and the new file in the list, which can be opened', (
    tester,
  ) async {
    final phone = await phoneWithSongs(tester, isOn: true, job: _running);
    await open(tester, phone);
    phone.folder.addFile(fullBackupFolderUri, fullBackupName, Uint8List(3 * 1024 * 1024));
    phone.jobs.end(saved);
    await settleBackup(tester);
    expect(find.text('Backed up with 3 songs to Backups/$fullBackupName'), findsOneWidget);
    expect(find.byType(FullBackupLeftOutSheet), findsNothing);
    expect(await untoldEnd(tester, phone), isNull);
    phone.restore.files[_newBackupAddress] = (
      kind: PickedWithoutSongsKind.damaged,
      smallZip: Uint8List(0),
      counts: const SongRestoreCounts(toAdd: 0),
    );
    await tapText(tester, 'Today, 9:30 AM · With songs');
    expect(phone.restore.opened, [_newBackupAddress]);
    expect(find.text('This backup is damaged'), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('songs left out: the sheet, and the end is forgotten when it closes', (tester) async {
    final phone = await phoneWithSongs(tester, isOn: true, job: _running);
    await open(tester, phone);
    phone.jobs.end((folder) => saved(folder, leftOut: 7));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: find.byType(SnackBar),
        matching: find.text('Backup saved, but 7 songs are missing from it'),
      ),
      findsOneWidget,
    );
    await settleBackup(tester, 8);
    expect(
      find.descendant(
        of: find.byType(FullBackupLeftOutSheet),
        matching: find.text('Backup saved, but 7 songs are missing from it'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Lost song'), findsNWidgets(3));
    expect(await untoldEnd(tester, phone), isA<FullBackupSaved>(), reason: 'not seen to its end');
    await tapText(tester, 'Show all 7');
    expect(find.textContaining('Lost song', skipOffstage: false), findsNWidgets(7));
    await tapText(tester, 'Done');
    expect(find.byType(FullBackupLeftOutSheet), findsNothing);
    expect(await untoldEnd(tester, phone), isNull);
    await settleBackup(tester, 8);
    expect(find.byType(FullBackupLeftOutSheet), findsNothing);
    await closeBackupApp(tester);
  });

  const cards = <(FullBackupEnd, String, String, String)>[
    (
      FullBackupNoRoom(folder: backupsFolder, neededBytes: 5 * gigabyte, freeBytes: gigabyte),
      'Not enough room',
      'The backup needs 5.0\u00a0GB. Backups has 1.0\u00a0GB free. Nothing was saved.',
      'Choose folder',
    ),
    (
      FullBackupNoRoom(folder: backupsFolder, neededBytes: 5 * gigabyte),
      'Not enough room',
      'The backup needs 5.0\u00a0GB. Backups has less free. Nothing was saved.',
      'Choose folder',
    ),
    (
      FullBackupCardLimit(folder: backupsFolder, neededBytes: 5 * gigabyte),
      'This SD card can’t hold a file this big',
      'Its format allows files up to 4\u00a0GB; this backup needs 5.0\u00a0GB. Choose a folder on your phone.',
      'Choose folder',
    ),
    (
      FullBackupFolderGone(folder: backupsFolder),
      'The backup with your songs failed',
      'Suzu can’t save to Backups. The folder may have been deleted, or the SD card taken out. Your songs are fine.',
      'Choose folder',
    ),
    (
      FullBackupNoSongReadable(folder: backupsFolder, leftOut: []),
      'The backup with your songs failed',
      'Suzu couldn’t read any of your songs, so nothing was saved. If they are on an SD card, check that it is in your phone.',
      'Try again',
    ),
    (
      FullBackupFailed(folder: backupsFolder),
      'The backup with your songs failed',
      'Your earlier backups and your songs are fine.',
      'Try again',
    ),
    (
      FullBackupCutOff(folder: null),
      'The backup with your songs was cut off',
      'Make it again.',
      'Back up now',
    ),
  ];
  for (final (end, title, body, button) in cards) {
    testWidgets('$title: ${end.runtimeType}, $body', (tester) async {
      final phone = await phoneWithSongs(tester, isOn: true, job: end);
      await open(tester, phone);
      expect(find.text(title), findsOneWidget);
      expect(find.text(body), findsOneWidget);
      expect(await untoldEnd(tester, phone), isNotNull, reason: 'the card still shows');
      await tester.tap(find.widgetWithText(PillButton, button).first);
      await settleBackup(tester);
      expect(phone.jobs.started, hasLength(1));
      expect(find.text('Backing up your songs'), findsOneWidget);
      await closeBackupApp(tester);
    });
  }

  testWidgets('a card that was seen is gone after the page closed', (tester) async {
    final phone = await phoneWithSongs(tester, job: const FullBackupFailed(folder: backupsFolder));
    final container = phone.container();
    await open(tester, phone, container: container);
    await tester.pumpWidget(const SizedBox());
    await settleBackup(tester);
    expect(await untoldEnd(tester, phone), isNull);
    await open(tester, phone, container: container);
    expect(find.text('The backup with your songs failed'), findsNothing);
    await closeBackupApp(tester);
  });

  testWidgets('nothing is told while another app is in front', (tester) async {
    final phone = await phoneWithSongs(tester, job: _running);
    await open(tester, phone);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    phone.jobs.end(saved);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    expect(await untoldEnd(tester, phone), isNotNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleBackup(tester);
    expect(find.textContaining('Backed up with 3 songs'), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('the Restore page lists backups with songs too', (tester) async {
    final phone = await phoneWithSongs(tester);
    phone.folder.addFile(fullBackupFolderUri, fullBackupName, Uint8List(10));
    await open(tester, phone, page: const RestorePage());
    expect(find.byType(BackupFileRow), findsNWidgets(2));
    expect(find.textContaining('With songs'), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('a screen reader hears the switch, the progress and Stop', (tester) async {
    final semantics = tester.ensureSemantics();
    final phone = await phoneWithSongs(tester, isOn: true, job: _running);
    await open(tester, phone);
    expect(find.bySemanticsLabel(RegExp('287 of 646 songs · 44')), findsOneWidget);
    expect(
      tester.getSemantics(find.widgetWithText(PillButton, 'Stop')),
      isSemantics(label: 'Stop', isButton: true, isEnabled: true, hasTapAction: true),
    );
    await show(tester, find.text('Include your songs'));
    expect(
      tester.getSemantics(find.text('Include your songs')),
      isSemantics(hasToggledState: true, isToggled: true, isEnabled: true, hasTapAction: true),
    );
    await expectAccessibleTapTargets(tester);
    semantics.dispose();
    await closeBackupApp(tester);
  });

  final looks = [
    for (final brightness in Brightness.values)
      for (final (scale, size) in [(1.0, phoneSize), (largeTextScale, const Size(320, 700))])
        for (final direction in TextDirection.values) (brightness, scale, size, direction),
  ];
  for (final (brightness, scale, size, direction) in looks) {
    for (final job in [_running, cards.first.$1, cards[2].$1, saved(null, leftOut: 7)]) {
      testWidgets('${job.runtimeType} holds its words: ${brightness.name}, $scale, ${size.width}, '
          '${direction.name}', (tester) async {
        final phone = await phoneWithSongs(tester, isOn: true, job: job);
        phone.folder.addFile(fullBackupFolderUri, fullBackupName, Uint8List(10));
        await open(
          tester,
          phone,
          brightness: brightness,
          textScale: scale,
          size: size,
          textDirection: direction,
        );
        await settleBackup(tester);
        if (job is FullBackupSaved) {
          expect(find.byType(FullBackupLeftOutSheet), findsOneWidget);
          await show(tester, find.text('Show all 7'));
        } else {
          await show(tester, find.text('Include your songs'));
          await show(tester, find.textContaining('With songs'));
        }
        expect(tester.takeException(), isNull);
        await closeBackupApp(tester);
      });
    }
  }
}
