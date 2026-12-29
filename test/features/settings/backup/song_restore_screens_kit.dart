import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/song_restore_messages.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/features/settings/backup/restore_page.dart';
import 'package:music_player/platform/fake_file_picker_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../../core/ui_test_kit.dart';
import '../../../data/backup/backup_test_kit.dart';
import '../../../data/backup/song_restore_kit.dart';
import '../../analysis_fakes.dart';
import 'full_backup_kit.dart';

const allNew = SongRestoreCounts(toAdd: 3, songBytes: 12 * 1024 * 1024);

/// The app's screens on a [RestorePhone], with the messages of other pages.
class RestoreScreens {
  RestoreScreens(this.tester, this.phone);

  final WidgetTester tester;
  final RestorePhone phone;
  final FakeFilePickerService picker = FakeFilePickerService();
  final Directory _copies = temporaryFolderOfTest();
  Brightness brightness = Brightness.light;
  double textScale = 1;
  TextDirection? direction;

  static Future<RestoreScreens> create(
    WidgetTester tester, {
    List<String> unticked = const [],
  }) async {
    late RestorePhone phone;
    await tester.runAsync(() async => phone = await RestorePhone.create(unticked: unticked));
    final screens = RestoreScreens(tester, phone);
    phone.screenOverrides = [
      filePickerServiceProvider.overrideWithValue(screens.picker),
      systemServiceProvider.overrideWithValue(FakeSystemService()),
      core.clockProvider.overrideWithValue(core.FixedClock(DateTime(2026, 12, 6, 9, 30))),
      ...FakeAnalysis().overrides,
    ];
    return screens;
  }

  /// A new run of the app; Home shows, or the Restore page.
  Future<void> startApp({bool onRestorePage = false}) async {
    await tester.pumpWidget(const SizedBox());
    phone.startApp();
    final home = themedApp(
      const Scaffold(body: Text('Home')),
      brightness: brightness,
      textScale: textScale,
      navigatorKey: phone.app.read(rootNavigatorKeyProvider),
      textDirection: direction,
      disableAnimations: true,
    );
    await tester.pumpWidget(UncontrolledProviderScope(container: phone.app, child: home));
    phone.app.read(songRestoreMessagesProvider);
    await settle();
    if (onRestorePage) await openRestorePage();
  }

  Future<void> settle([int times = 5]) => settleBackup(tester, times);

  NavigatorState get _navigator => phone.app.read(rootNavigatorKeyProvider).currentState!;

  Future<void> openRestorePage() async {
    _navigator.push(MaterialPageRoute<void>(builder: (_) => const RestorePage()));
    await settle();
  }

  Future<void> closeTop() async {
    _navigator.pop();
    await settle();
  }

  /// "Choose a backup file…" and the full backup in Android's picker.
  Future<void> pick({SongRestoreCounts counts = allNew, PickedWithoutSongsKind? kind}) async {
    phone.restore.files[pickedAddress] = (
      kind: kind,
      smallZip: encodeBackupZip(phone.backup),
      counts: counts,
    );
    picker.picks.add(
      FakePickedFile(
        name: fullBackupName,
        address: pickedAddress,
        bytes: kind == null ? Uint8List(0) : encodeBackupZip(phone.backup),
        folder: _copies,
      ),
    );
    await tap('Choose a backup file…');
  }

  bool get hasCopy => _copies.listSync().isNotEmpty;

  Future<void> tap(String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pump();
    await tester.tap(find.text(text).last);
    await settle();
  }

  /// Android has written the songs.
  Future<void> songsBack({List<RestoredSong>? songs, bool areListed = true}) async {
    final written = areListed ? [backupPop, backupRock, movedOutside] : <SongRecord>[];
    phone.library.songs = [...phone.library.songs, ...written];
    phone.restore.songsBack(songs ?? allBack);
    await settle(12);
  }

  Future<T> real<T extends Object>(Future<T> Function() read) async =>
      (await tester.runAsync(read))!;

  Future<void> expectRestored() => tester.runAsync(phone.expectAllRestored);
  Future<void> expectUntouched() async =>
      expect(await real(phone.userData), phone.before, reason: 'nothing was replaced');

  Future<void> close() => closeBackupApp(tester);
}
