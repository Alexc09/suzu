import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/rescue/song_rescue_flow.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/player_bar/song_queue_items.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_player_service.dart';
import 'package:music_player/platform/fake_song_rescue_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_rescue_service.dart';

import '../core/ui_test_kit.dart';
import '../data/test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  late AppDatabase db;
  late FakePlayerService player;
  late FakeSongRescueService songs;
  late ProviderContainer container;
  late List<int> ids;

  setUp(() async {
    db = inMemoryDatabase();
    player = FakePlayerService();
    songs = FakeSongRescueService()..broken.add((mediaStoreId: 1, fileName: 'one.mp3'));
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        playerServiceProvider.overrideWithValue(player),
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        songRescueServiceProvider.overrideWithValue(songs),
      ],
    );
    ids = await seedSongs(db, [scannedSong(1, title: 'Long drive'), scannedSong(2)]);
  });
  tearDown(() async {
    container.dispose();
    player.dispose();
    await db.close();
  });

  Future<void> show(
    WidgetTester tester, {
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildAppTheme(AppThemeChoice.system, brightness),
          navigatorKey: container.read(rootNavigatorKeyProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const Scaffold(),
        ),
      ),
    );
  }

  Future<void> start(WidgetTester tester) async {
    unawaited(container.read(songRescueFlowProvider).askAtStart());
    await tester.pumpAndSettle();
  }

  const title = 'The app closed while it was saving “Long drive”';

  for (final brightness in Brightness.values) {
    testWidgets('the sheet fits at 200% text, ${brightness.name}', (tester) async {
      await show(tester, brightness: brightness, textScale: 2);
      await start(tester);
      expect(find.text(title), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Put the song back: can’t be closed meanwhile, then says so', (tester) async {
    await show(tester);
    await start(tester);
    final gate = songs.gate = Completer<void>();
    await tester.tap(find.text('Put the song back'));
    await tester.pump();
    expect(find.text('Putting it back…'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pump(const Duration(seconds: 1));
    await tester.fling(find.text(title), const Offset(0, 400), 3000);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(title), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text(title), findsNothing);
    expect(find.text('“Long drive” is as it was before'), findsOneWidget);
    expect(songs.putBackIds, [1]);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('no button is cut off on a narrow phone', (tester) async {
    usePhoneWindow(tester, size: const Size(360, 780));
    await show(tester);
    await start(tester);
    for (final label in ['Not now', 'Put the song back']) {
      expectTextWhole(tester, find.text(label), within: find.widgetWithText(PillButton, label));
    }
  });

  testWidgets('Not now leaves it for the next start', (tester) async {
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(songs.putBackIds, isEmpty);
    await start(tester);
    expect(find.text(title), findsOneWidget);
  });

  testWidgets('a no to Android’s question keeps the sheet open', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.accessDenied,
      rescuedPath: null,
      otherFilePath: null,
    ));
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(find.text('Put the song back'), findsOneWidget);
  });

  testWidgets('a no to Android’s question leaves the player on the song', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.accessDenied,
      rescuedPath: null,
      otherFilePath: null,
    ));
    final rows = await container.read(libraryRepositoryProvider).songsByIds(ids);
    await player.setQueue([
      for (final song in songsInOrder(ids, rows)) queueItemForSong(song),
    ], startPositionMs: 60000);
    final commandsBefore = player.commandCount;
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(player.commandCount, commandsBefore);
    expect((player.state.currentSongId, player.state.isPlaying), (ids[0], true));
    await player.pause();
  });

  testWidgets('the player leaves the song before it is put back', (tester) async {
    final rows = await container.read(libraryRepositoryProvider).songsByIds(ids);
    await player.setQueue([for (final song in songsInOrder(ids, rows)) queueItemForSong(song)]);
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(player.state.currentSongId, ids[1]);
    await player.pause();
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('a song that can’t be put back: says where the old one is', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.failed,
      rescuedPath: 'Music/Rescued songs/one.mp3',
      otherFilePath: null,
    ));
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(find.text('“Long drive” is saved in another folder'), findsOneWidget);
    expect(
      find.text(
        'It couldn’t go back to its old place. The whole song is in Music/Rescued songs/one.mp3.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a song that is neither put back nor saved: the app keeps it', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.failed,
      rescuedPath: null,
      otherFilePath: null,
    ));
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t put “Long drive” back'), findsOneWidget);
  });

  testWidgets('a file the user copied to the song’s place: says where it is now', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.putBack,
      rescuedPath: null,
      otherFilePath: 'Music/Rescued songs/one.mp3',
    ));
    usePhoneWindow(tester, size: const Size(360, 780));
    await show(tester, textScale: 2);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    const message =
        '“Long drive” is as it was before. '
        'The file that was in its place is in Music/Rescued songs/one.mp3.';
    expect(find.text(message), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('a song that can’t be put back also says where the user’s file is', (tester) async {
    songs.nextResults.add((
      outcome: SongPutBackOutcome.failed,
      rescuedPath: 'Music/Rescued songs/one (1).mp3',
      otherFilePath: 'Music/Rescued songs/one.mp3',
    ));
    await show(tester);
    await start(tester);
    await tester.tap(find.text('Put the song back'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'It couldn’t go back to its old place. The whole song is in Music/Rescued songs/one (1).mp3.'
        '\n\nThe file that was in its place is in Music/Rescued songs/one.mp3.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('before a save only the songs it is about are asked for', (tester) async {
    await show(tester);
    final flow = container.read(songRescueFlowProvider);
    expect(await flow.askBefore([ids[1]]), isTrue);
    final isOneWhole = flow.askBefore([ids[0]]);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(await isOneWhole, isFalse);
  });
}
