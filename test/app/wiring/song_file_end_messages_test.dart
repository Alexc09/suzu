import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/song_file_end_messages.dart';
import 'package:music_player/app/wiring/song_file_play.dart';
import 'package:music_player/app/wiring/song_file_wiring.dart';
import 'package:music_player/core/song_file/song_file_seam.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/settings/unticked_folders_store.dart';
import 'package:music_player/features/song_file/song_file_sheet.dart';
import 'package:music_player/features/song_file/song_file_state.dart';
import 'package:music_player/platform/fake_song_file_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_file_service.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import '../../features/song_file/song_file_kit.dart' show documents, live;

const String _file = 'Paper Lanterns (Edited).mp3';
const String _savedMessage = 'Saved “$_file”';
const String _savedInSheet = '“$_file” is saved';
const String _failedMessage = 'Couldn’t save “$_file”';
const String _noRoomMessage = '$_failedMessage\nNot enough room';
const String _stoppedMessage = 'Stopped saving “$_file”. Nothing was left behind.';
const String _goesOn = 'Saving goes on. Your notifications show how far it is.';

class _Play extends SongFilePlay {
  _Play(super.ref, this.played);

  final List<SongFileSaved> played;

  @override
  Future<void> play(SongFileSaved saved) async => played.add(saved);
}

/// A save can have its file already when Cancel arrives: it still ends as saved.
class _LateCancelFiles extends FakeSongFileService {
  bool isCancelTooLate = false;

  @override
  Future<void> cancel() async {
    if (!isCancelTooLate) return super.cancel();
    cancelCount++;
    finish();
  }
}

/// A page with the app's messages, and songs whose sheet can be opened.
class _App {
  _App(this.tester);

  final WidgetTester tester;
  final files = _LateCancelFiles()..folders.addAll({'tree:live': live});
  final system = FakeSystemService();
  final db = inMemoryDatabase();
  final sound = FakeSoundService(
    outputs: [
      SoundOutput(
        id: SoundOutput.phoneId,
        name: 'Phone',
        kind: SoundOutputKind.phoneSpeaker,
        isNew: false,
        sound: FakeSoundService.flat.copyWith(bassDb: 3),
      ),
    ],
  );
  final settings = InMemorySettingsStore({UntickedFoldersStore.untickedKey: <String>[]});
  final played = <SongFileSaved>[];
  final events = <String>[];

  /// Lets the library look for the new file until it is done.
  Completer<void>? holdSearch;
  late final List<int> songIds;
  late final ProviderContainer container;

  Future<void> start({bool isReady = true}) async {
    await tester.runAsync(
      () async => songIds = await seedSongs(db, [
        scannedSong(1, title: 'Paper Lanterns'),
        scannedSong(2, title: 'Blue Static'),
      ]),
    );
    usePhoneWindow(tester);
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedSettingsStoreProvider.overrideWithValue(settings),
        soundServiceProvider.overrideWithValue(sound),
        systemServiceProvider.overrideWithValue(system),
        songFileServiceProvider.overrideWithValue(files),
        isSongFileServiceReadyProvider.overrideWithValue(isReady),
        songFilePlayProvider.overrideWith((ref) => _Play(ref, played)),
        findSavedSongFileProvider.overrideWithValue(() async {
          events.add('search');
          await holdSearch?.future;
        }),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      container.dispose();
      await tester.runAsync(() async {
        await files.dispose();
        await db.close();
      });
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: themedApp(
          const SizedBox.expand(),
          navigatorKey: container.read(rootNavigatorKeyProvider),
        ),
      ),
    );
    container.read(songFileEndMessagesProvider);
  }

  Future<void> settle() async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> open([int song = 0]) async {
    final page = container.read(rootNavigatorKeyProvider).currentContext!;
    unawaited(openSongFileSheet(page, songIds[song], onPlay: played.add));
    await settle();
    expect(find.byType(SongFileSheet), findsOneWidget);
  }

  Future<void> tap(String text) async {
    await tester.tap(find.text(text));
    await settle();
  }

  /// To another app, through the states Android reports in order. [isStillSeen]: Suzu stays on the
  /// screen, under the notifications or beside the other app, and goes on drawing.
  void leave({bool isStillSeen = false}) => _passThrough([
    AppLifecycleState.inactive,
    if (!isStillSeen) ...[AppLifecycleState.hidden, AppLifecycleState.paused],
  ]);

  void comeBack({bool isStillSeen = false}) => _passThrough([
    if (!isStillSeen) ...[AppLifecycleState.hidden, AppLifecycleState.inactive],
    AppLifecycleState.resumed,
  ]);

  void _passThrough(List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  /// Suzu was swiped away and is opened again, while the music kept its process alive.
  Future<void> openAgain() async {
    files.openAgain();
    container
      ..invalidate(songFileEndMessagesProvider)
      ..read(songFileEndMessagesProvider);
    comeBack();
    await settle();
  }

  /// Saves from the sheet, then closes it.
  Future<void> saveAndClose() async {
    await open();
    await tap('Save');
    await tap('Close');
    expect(find.byType(SongFileSheet), findsNothing);
  }
}

void main() {
  setUpAll(loadAppFonts);

  Future<_App> startApp(WidgetTester tester, {bool isReady = true}) async {
    final app = _App(tester);
    await app.start(isReady: isReady);
    return app;
  }

  testWidgets('a save that ended while the app was closed is told at the next opening', (
    tester,
  ) async {
    final app = _App(tester);
    app.files.endWhileClosed(
      const SongFileStatus(
        songId: 1,
        fileName: _file,
        percent: 100,
        isRunning: false,
        savedMediaStoreId: 900,
        savedBytes: 9000000,
      ),
    );
    await app.start();
    await app.settle();
    expect(find.text(_savedMessage), findsOneWidget);
    await app.tap('Play');
    expect(app.played.single.mediaStoreId, 900);
  });

  group('exactly one says how it ended:', () {
    testWidgets('the open sheet', (tester) async {
      final app = await startApp(tester);
      await app.open();
      await app.tap('Save');
      app.files.finish();
      await app.settle();
      expect(find.text(_savedInSheet), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      expect(app.events, ['search']);
    });

    testWidgets('the open sheet, when Cancel came too late', (tester) async {
      final app = await startApp(tester);
      app.holdSearch = Completer();
      await app.open();
      await app.tap('Save');
      app.files.isCancelTooLate = true;
      await app.tap('Cancel');
      expect(app.files.cancelCount, 1);
      expect(find.text(_stoppedMessage), findsNothing);
      expect(find.text('Save'), findsNothing);
      app.holdSearch!.complete();
      await app.settle();
      expect(find.text(_savedInSheet), findsOneWidget);
      expect(find.text(_stoppedMessage), findsNothing);
    });

    testWidgets('the open sheet, when the save is cancelled in the notification', (tester) async {
      final app = await startApp(tester);
      await app.open();
      await app.tap('Save');
      await app.files.cancel();
      await app.settle();
      expect(find.text(_stoppedMessage), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      await app.tap('Add your equalizer too');
      expect(find.text(_stoppedMessage), findsNothing);
    });

    testWidgets('the app, when the sheet closed before the end', (tester) async {
      final app = await startApp(tester);
      await app.saveAndClose();
      expect(find.text(_goesOn), findsOneWidget);
      app.holdSearch = Completer();
      app.files.finish();
      await app.settle();
      // First the library looks for the file.
      expect(app.events, ['search']);
      expect(find.text(_savedMessage), findsNothing);
      app.holdSearch!.complete();
      await app.settle();
      expect(find.text(_savedMessage), findsOneWidget);
      expect(find.text(_goesOn), findsNothing);
    });

    testWidgets('the app, when the sheet closed while the library looks', (tester) async {
      final app = await startApp(tester);
      app.holdSearch = Completer();
      await app.open();
      await app.tap('Save');
      app.files.finish();
      await app.settle();
      await app.tap('Close');
      expect(find.byType(SnackBar), findsNothing);
      expect(app.files.closedCount, 0);
      app.holdSearch!.complete();
      await app.settle();
      expect(find.text(_savedMessage), findsOneWidget);
      expect(app.events, ['search']);
      expect(app.files.closedCount, 1);
    });

    testWidgets('the app, when it ends while the sheet slides away', (tester) async {
      final app = await startApp(tester);
      await app.open();
      await app.tap('Save');
      await tester.tap(find.text('Close'));
      await tester.pump();
      app.files.fail(SongFileProblem.writeFailed);
      await tester.pump(const Duration(milliseconds: 20));
      expect(find.byType(SongFileSheet), findsOneWidget);
      expect(find.text('Couldn’t save the file'), findsNothing);
      await app.settle();
      expect(find.text(_failedMessage), findsOneWidget);
      // Try again can still use the finished file.
      expect(app.files.closedCount, 0);
    });

    testWidgets('the app, while the sheet of another song is open', (tester) async {
      final app = await startApp(tester);
      await app.saveAndClose();
      await app.open(1);
      app.files.finish();
      await app.settle();
      expect(find.text(_savedMessage), findsOneWidget);
    });
  });

  testWidgets('Play plays the new file', (tester) async {
    final app = await startApp(tester);
    await app.open();
    await app.tap('Add your equalizer too');
    await app.tap('Save');
    await app.tap('Close');
    app.files.finish(savedBytes: 5000);
    await app.settle();
    await app.tap('Play');
    final saved = app.played.single;
    expect((saved.mediaStoreId, saved.fileName, saved.bytes), (900, _file, 5000));
    expect(saved.hasEqualizer, isTrue);
  });

  testWidgets('no Play for a file that Android does not know yet', (tester) async {
    final app = await startApp(tester);
    await app.saveAndClose();
    app.files.finish(savedMediaStoreId: null);
    await app.settle();
    expect(find.text(_savedMessage), findsOneWidget);
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('in a folder unticked in the library: the form, the sheet and the app say so', (
    tester,
  ) async {
    final app = await startApp(tester);
    app.settings.saved = {
      UntickedFoldersStore.untickedKey: ['/storage/emulated/0/Music/Suzu'],
    };
    await app.open();
    expect(find.textContaining('the file won’t show in your library'), findsOneWidget);
    await app.tap('Save');
    app.files.finish();
    await app.settle();
    expect(find.textContaining('it isn’t in your library'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
    await app.tap('Done');

    await app.saveAndClose();
    app.files.finish();
    await app.settle();
    expect(find.text('$_savedMessage in Music/Suzu'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('outside the music folders: says where, without Play', (tester) async {
    final app = await startApp(tester);
    app.files.running = const SongFileStatus(
      songId: 1,
      fileName: _file,
      percent: 50,
      isRunning: true,
      folder: documents,
    );
    app.files.finish();
    await app.settle();
    expect(find.text('Saved “$_file” in Documents'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
  });

  group('failed:', () {
    testWidgets('Try again opens the form as it was, and keeps the finished file', (tester) async {
      final app = await startApp(tester);
      app.system.folderToPick = live;
      await app.open();
      await tester.enterText(find.byType(TextField), 'Mine');
      await app.tap('Add your equalizer too');
      await app.tap('Music/Suzu');
      await app.tap('Save');
      await app.tap('Close');
      app.files.fail(SongFileProblem.noSpace);
      await app.settle();
      expect(find.text('Couldn’t save “Mine.mp3”\nNot enough room'), findsOneWidget);
      await app.tap('Try again');
      expect(find.byType(SongFileSheet), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Mine');
      expect(find.text('Music/Live'), findsOneWidget);
      expect(app.files.closedCount, 0);
      await app.tap('Save');
      final [first, second] = app.files.starts;
      expect(second.nameWithoutExtension, 'Mine');
      expect((second.treeUri, second.withEqualizer), ('tree:live', true));
      expect((first.treeUri, first.withEqualizer), ('tree:live', true));
    });

    testWidgets('without Try again the finished file is let go', (tester) async {
      final app = await startApp(tester);
      await app.saveAndClose();
      app.files.fail(SongFileProblem.writeFailed);
      await app.settle();
      expect(app.files.closedCount, 0);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      expect(find.text(_failedMessage), findsNothing);
      expect(app.files.closedCount, 1);
    });

    testWidgets('a start that throws after the sheet closed is told too', (tester) async {
      final app = await startApp(tester);
      app.files
        ..holdStart = Completer()
        ..startError = const SongFileException(SongFileProblem.writeFailed);
      await app.saveAndClose();
      app.files.holdStart!.complete();
      await app.settle();
      expect(find.text(_failedMessage), findsOneWidget);
    });
  });

  for (final isStillSeen in [false, true]) {
    group('ends while Suzu is ${isStillSeen ? 'seen but not in front' : 'in the background'}:', () {
      /// Longer than a message shows.
      Future<void> beAway(_App app) async {
        await app.settle();
        expect(find.byType(SnackBar), findsNothing);
        for (var i = 0; i < 10; i++) {
          await app.tester.pump(const Duration(seconds: 1));
        }
      }

      Future<_App> leaveDuringSave(WidgetTester tester) async {
        final app = await startApp(tester);
        await app.saveAndClose();
        await tester.pumpAndSettle(const Duration(seconds: 5));
        app.leave(isStillSeen: isStillSeen);
        return app;
      }

      testWidgets('saved: told once back in front, with Play', (tester) async {
        final app = await leaveDuringSave(tester);
        app.files.finish();
        await beAway(app);
        // The library does not wait.
        expect(app.events, ['search']);
        expect(app.files.closedCount, 0);
        app.comeBack(isStillSeen: isStillSeen);
        await app.settle();
        expect(find.text(_savedMessage), findsOneWidget);
        await app.tap('Play');
        expect(app.played.single.mediaStoreId, 900);
        await tester.pumpAndSettle(const Duration(seconds: 5));
        app
          ..leave(isStillSeen: isStillSeen)
          ..comeBack(isStillSeen: isStillSeen);
        await app.settle();
        expect(find.text(_savedMessage), findsNothing);
      });

      testWidgets('failed: keeps the finished file for Try again', (tester) async {
        final app = await leaveDuringSave(tester);
        app.files.fail(SongFileProblem.noSpace);
        await beAway(app);
        expect(app.files.closedCount, 0);
        app.comeBack(isStillSeen: isStillSeen);
        await app.settle();
        expect(find.text(_noRoomMessage), findsOneWidget);
        await app.tap('Try again');
        expect(find.byType(SongFileSheet), findsOneWidget);
        expect(app.files.closedCount, 0);
      });

      testWidgets('failed, without Try again: let go only after it was seen', (tester) async {
        final app = await leaveDuringSave(tester);
        app.files.fail(SongFileProblem.noSpace);
        await beAway(app);
        app.comeBack(isStillSeen: isStillSeen);
        await app.settle();
        expect(app.files.closedCount, 0);
        await tester.pumpAndSettle(const Duration(seconds: 5));
        expect(app.files.closedCount, 1);
      });

      testWidgets('only the newest of several is told', (tester) async {
        final app = await leaveDuringSave(tester);
        final save = app.files.running!;
        app.files.fail(SongFileProblem.noSpace);
        app.files.running = save;
        await app.files.cancel();
        await beAway(app);
        app.comeBack(isStillSeen: isStillSeen);
        await app.settle();
        expect(find.text(_stoppedMessage), findsOneWidget);
        await tester.pumpAndSettle(const Duration(seconds: 5));
        expect(find.byType(SnackBar), findsNothing);
        expect(app.files.closedCount, 1);
      });
    });
  }

  group('swiped away before the end was seen:', () {
    testWidgets('saved: told at the next opening, and then no more', (tester) async {
      final app = await startApp(tester);
      await app.saveAndClose();
      app.leave();
      app.files.finish();
      await app.settle();
      await app.openAgain();
      expect(find.text(_savedMessage), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      app.leave();
      await app.openAgain();
      expect(find.text(_savedMessage), findsNothing);
    });

    testWidgets('failed: told at the next opening, with the finished file', (tester) async {
      final app = await startApp(tester);
      await app.saveAndClose();
      app.leave();
      app.files.fail(SongFileProblem.writeFailed);
      await app.settle();
      await app.openAgain();
      expect(find.text(_failedMessage), findsOneWidget);
      expect(app.files.keptEnd, isNotNull);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      expect(app.files.keptEnd, isNull);
    });

    testWidgets('saved in the open sheet: seen only once Suzu is in front', (tester) async {
      final app = await startApp(tester);
      await app.open();
      await app.tap('Save');
      app.leave();
      app.files.finish();
      await app.settle();
      expect(app.files.keptEnd, isNotNull);
      app.comeBack();
      await app.settle();
      expect(find.text(_savedInSheet), findsOneWidget);
      expect(app.files.keptEnd, isNull);
    });
  });

  testWidgets('an older failure message does not let go of a newer finished file', (tester) async {
    final app = await startApp(tester);
    await app.saveAndClose();
    await app.open(1);
    app.files.fail(SongFileProblem.writeFailed);
    await app.settle();
    expect(find.text(_failedMessage), findsOneWidget);
    await app.tap('Save');
    expect(find.text(_failedMessage), findsOneWidget);
    app.files.fail(SongFileProblem.noSpace);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(find.text(_failedMessage), findsNothing);
    expect(app.files.keptEnd?.songId, app.songIds[1]);
    expect(app.files.closedCount, 0);
  });

  testWidgets('cancelled in the notification', (tester) async {
    final app = await startApp(tester);
    await app.saveAndClose();
    await app.files.cancel();
    await app.settle();
    expect(find.text(_stoppedMessage), findsOneWidget);
  });

  testWidgets('with a sheet open, the message shows over it', (tester) async {
    final app = await startApp(tester);
    await app.saveAndClose();
    final page = app.container.read(rootNavigatorKeyProvider).currentContext!;
    unawaited(showAppBottomSheet<void>(context: page, builder: (_) => const SizedBox(height: 600)));
    await app.settle();
    app.files.fail(SongFileProblem.writeFailed);
    await app.settle();
    expect(find.text(_failedMessage).hitTestable(), findsOneWidget);
    await app.tap('Try again');
    expect(find.byType(SongFileSheet), findsOneWidget);
    expect(find.text(_failedMessage), findsNothing);
  });

  testWidgets('says nothing while the phone’s side is not there', (tester) async {
    final app = await startApp(tester, isReady: false);
    await app.saveAndClose();
    app.files.finish();
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(find.byType(SnackBar), findsNothing);
    expect(app.events, isEmpty);
  });
}
