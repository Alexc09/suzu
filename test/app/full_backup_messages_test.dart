import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/full_backup_messages.dart';
import 'package:music_player/features/settings/backup/backup_page.dart';
import 'package:music_player/features/settings/backup/full_backup_widgets.dart';
import 'package:music_player/platform/full_backup_service.dart';

import '../core/ui_test_kit.dart';
import '../features/settings/backup/full_backup_kit.dart';

const _running = FullBackupRunning(folder: backupsFolder, songCount: 3, songsDone: 1, percent: 30);

void main() {
  setUpAll(loadAppFonts);

  Future<ProviderContainer> startApp(WidgetTester tester, FullBackupPhone phone) async {
    usePhoneWindow(tester);
    await tester.runAsync(phone.addSongs);
    final container = phone.container();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          const Text('Home'),
          navigatorKey: container.read(rootNavigatorKeyProvider),
          disableAnimations: true,
        ),
      ),
    );
    container.read(fullBackupMessagesProvider);
    await settleBackup(tester);
    return container;
  }

  testWidgets('a cut-off backup is told when Android finds it, and leads to its card', (
    tester,
  ) async {
    final phone = FullBackupPhone();
    await startApp(tester, phone);
    expect(find.byType(SnackBar), findsNothing);
    phone.jobs.tellCutOff();
    await settleBackup(tester);
    expect(find.text('The backup with your songs was cut off. Make it again.'), findsOneWidget);
    await tester.tap(find.text('Show'));
    await settleBackup(tester);
    expect(find.byType(BackupPage), findsOneWidget);
    expect(find.text('The backup with your songs was cut off'), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('one that was cut off before anybody listened is told too', (tester) async {
    await startApp(tester, FullBackupPhone(job: const FullBackupCutOff(folder: null)));
    expect(find.textContaining('was cut off'), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('saved while another page shows: told once, then forgotten', (tester) async {
    final phone = FullBackupPhone(job: _running);
    await startApp(tester, phone);
    phone.jobs.end(saved);
    await settleBackup(tester);
    expect(find.textContaining('Backed up with 3 songs'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await settleBackup(tester);
    expect(find.byType(SnackBar), findsNothing);
    expect(await untoldEnd(tester, phone), isNull);
    await closeBackupApp(tester);
  });

  testWidgets('songs left out are kept until their sheet was open', (tester) async {
    final phone = FullBackupPhone(job: _running);
    await startApp(tester, phone);
    phone.jobs.end((folder) => saved(folder, leftOut: 1));
    await settleBackup(tester);
    expect(find.text('Backup saved, but 1 song is missing from it'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await settleBackup(tester);
    expect(await untoldEnd(tester, phone), isNotNull);
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(MaterialPageRoute<void>(builder: (_) => const BackupPage()));
    await settleBackup(tester, 8);
    expect(find.byType(FullBackupLeftOutSheet), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('songs left out are told again when the Backup page closes before their sheet', (
    tester,
  ) async {
    final phone = FullBackupPhone(job: _running);
    await startApp(tester, phone);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => const BackupPage())));
    await settleBackup(tester);
    phone.jobs.end((folder) => saved(folder, leftOut: 7));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 300));
    navigator.pop();
    // Fine frames: the page is gone before its sheet would open.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 25; i++) {
      await settleBackup(tester, 1);
    }
    expect(find.byType(BackupPage), findsNothing);
    expect(find.byType(FullBackupLeftOutSheet), findsNothing);
    expect(find.text('Backup saved, but 7 songs are missing from it'), findsOneWidget);
    await tester.tap(find.text('Show'));
    await settleBackup(tester, 8);
    expect(find.byType(FullBackupLeftOutSheet), findsOneWidget);
    await closeBackupApp(tester);
  });

  testWidgets('waits while another app is in front, and is silent over the Backup page', (
    tester,
  ) async {
    final phone = FullBackupPhone(job: _running);
    await startApp(tester, phone);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    phone.jobs.end((folder) => FullBackupFailed(folder: folder));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleBackup(tester);
    expect(find.text('The backup with your songs failed'), findsOneWidget);
    await tester.tap(find.text('Show'));
    await settleBackup(tester);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('The backup with your songs failed'), findsOneWidget, reason: 'its card');
    await closeBackupApp(tester);
  });
}
