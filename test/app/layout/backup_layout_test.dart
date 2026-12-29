import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/widgets/action_rows.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/undo_snackbar.dart';
import 'package:music_player/data/backup/backup_analysis.dart';
import 'package:music_player/data/backup/backup_chords.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/backup/backup_file_exception.dart';
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/backup/backup_restore_plan.dart';
import 'package:music_player/data/backup/backup_service.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/effects_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/features/settings/backup/backup_page.dart';
import 'package:music_player/features/settings/backup/backup_view_model.dart';
import 'package:music_player/features/settings/backup/restore_page.dart';
import 'package:music_player/features/settings/backup/restore_sheets.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../core/ui_test_kit.dart';
import '../../data/backup/backup_test_kit.dart' show seedPlaylist, temporaryFolderOfTest;
import '../../data/test_kit.dart';
import 'layout_test_kit.dart';

const String _folderUri = 'content://tree/primary%3AMusic%2FBackups';
const String _fileName = 'backup-2026-12-05-0300.zip';

/// The day after [_fileName]'s.
final core.Clock _clock = core.FixedClock(DateTime(2026, 12, 6, 9, 30));
final DateTime _madeAt = DateTime(2026, 12, 5, 3);

/// Backup and Restore with a backup folder, and the sheets of a restore, hold their words in every
/// language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  /// Opens [page] on a phone with a backup folder. [backups] are the files in it.
  Future<ProviderContainer> openPage(
    WidgetTester tester,
    Widget page, {
    List<String> backups = const [],
    bool isFolderGone = false,
  }) async {
    await pumpLayoutApp(tester);
    final db = inMemoryDatabase();
    final folder = FakeBackupFolderService();
    for (final name in backups) {
      folder.addFile(_folderUri, name, Uint8List(1500000));
    }
    if (isFolderGone) folder.unavailableFolders.add(_folderUri);
    final temporaryFolder = temporaryFolderOfTest();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        sharedSettingsStoreProvider.overrideWithValue(
          InMemorySettingsStore({
            BackupSettingsStore.folderUriKey: _folderUri,
            BackupSettingsStore.folderLabelKey: 'Backups',
          }),
        ),
        backupFolderServiceProvider.overrideWithValue(folder),
        songRestoreServiceProvider.overrideWithValue(const NoSongRestoreService()),
        soundServiceProvider.overrideWithValue(FakeSoundService()),
        core.clockProvider.overrideWithValue(_clock),
        backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async => await work()),
        backupTemporaryFolderProvider.overrideWithValue(() async => temporaryFolder),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    await tester.runAsync(() => seedPlaylist(db, 'Evening', const []));
    await openLayout(tester, (context) {
      unawaited(
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            builder: (_) => UncontrolledProviderScope(container: container, child: page),
          ),
        ),
      );
    });
    expect(container.read(backupViewModelProvider).isLoaded, isTrue);
    return container;
  }

  const backups = [
    _fileName,
    'backup-2026-12-05-0300-before-restore.zip',
    'backup-2026-11-28-0300.zip',
  ];

  testWidgets('Backup with backups, automatic on and off', (tester) async {
    final container = await openPage(tester, const BackupPage(), backups: backups);
    expect(container.read(backupViewModelProvider).backups, hasLength(backups.length));
    final faults = await layoutFaultsOf(tester, 'Backup with backups');

    await tester.runAsync(
      () => container.read(backupViewModelProvider.notifier).setAutomatic(false),
    );
    await settleLayout(tester);
    faults.addAll(await layoutFaultsOf(tester, 'Backup automatic off'));
    expectNoLayoutFaults(faults);
  });

  testWidgets('Backup with an empty folder', (tester) async {
    await openPage(tester, const BackupPage());
    await expectLayoutHolds(tester, 'Backup folder empty');
  });

  testWidgets('Backup after a failed backup', (tester) async {
    final container = await openPage(tester, const BackupPage(), isFolderGone: true);
    // Not awaited: it waits for frames.
    unawaited(container.read(backupViewModelProvider.notifier).backUpNow());
    await settleLayout(tester);
    expect(container.read(backupViewModelProvider).hasFailed, isTrue);
    await expectLayoutHolds(tester, 'Backup failed');
  });

  testWidgets('Restore: the list', (tester) async {
    await openPage(tester, const RestorePage(), backups: backups);
    expect(find.byType(BackupFileRow), findsNWidgets(backups.length));
    await expectLayoutHolds(tester, 'Restore list');
  });

  testWidgets('Restore: a folder without backups', (tester) async {
    await openPage(tester, const RestorePage());
    await expectLayoutHolds(tester, 'Restore empty folder');
  });

  testWidgets('Restore: a folder that is gone', (tester) async {
    await openPage(tester, const RestorePage(), isFolderGone: true);
    await expectLayoutHolds(tester, 'Restore folder gone');
  });

  Future<void> openSheet(WidgetTester tester, Widget sheet) async {
    await pumpLayoutApp(tester);
    await openLayout(tester, (context) {
      unawaited(showAppBottomSheet<void>(context: context, builder: (_) => sheet));
    });
    expect(find.byWidget(sheet), findsOneWidget);
  }

  for (final (name, document) in [('confirm', _document), ('results', _results)]) {
    testWidgets('Restore sheet: $name, then restoring', (tester) async {
      await openSheet(
        tester,
        RestoreConfirmSheet(
          document: document,
          fileName: _fileName,
          madeAt: _madeAt,
          clock: _clock,
          onRestore: () => Completer<void>().future,
        ),
      );
      final faults = await layoutFaultsOf(tester, 'Restore $name');

      await tester.tap(
        find.descendant(of: find.byType(SheetActions), matching: find.byType(PillButton)).last,
      );
      await settleLayout(tester);
      faults.addAll(await layoutFaultsOf(tester, 'Restore $name restoring'));
      expectNoLayoutFaults(faults);
    });
  }

  for (final problem in BackupFileProblem.values) {
    testWidgets('Restore sheet: wrong file, ${problem.name}', (tester) async {
      await openSheet(tester, RestoreWrongFileSheet(problem: problem, fileName: _fileName));
      final faults = await layoutFaultsOf(tester, 'Restore wrong file ${problem.name}');
      expectNoLayoutFaults(faults);
    });
  }

  for (final (name, addedSongs) in [('some', 1), ('none', 0)]) {
    testWidgets('Restore sheet: done, $name of the song analysis added', (tester) async {
      await openSheet(
        tester,
        RestoreDoneSheet(
          outcome: _Outcome(addedSongs),
          fileName: _fileName,
          madeAt: _madeAt,
          clock: _clock,
        ),
      );
      expect(find.byType(ListMoreButton, skipOffstage: false), findsOneWidget);
      for (final words in ['Notes on songs', 'Your choice of music folders']) {
        expect(find.textContaining(words, skipOffstage: false), findsWidgets, reason: words);
      }
      final faults = await layoutFaultsOf(tester, 'Restore done $name');
      expectNoLayoutFaults(faults);
    });
  }

  testWidgets('What the results from the computer added', (tester) async {
    await pumpLayoutApp(tester);
    final faults = <String>{};
    final messages = <String, String Function(AppLocalizations)>{
      'both': (l10n) => l10n.backupResultsAddedBothSnack(1200, 1200),
      'nothing': (l10n) => l10n.backupResultsNothingToAddSnack,
    };
    for (final MapEntry(key: name, value: wordsOf) in messages.entries) {
      faults.addAll(
        await layoutFaultsOf(
          tester,
          'Results added $name',
          before: () async {
            final context = layoutContext(tester);
            final message = wordsOf(AppLocalizations.of(context));
            showAppSnackBar(context, message: message);
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 800));
            expect(find.text(message), findsOne);
          },
        ),
      );
    }
    expectNoLayoutFaults(faults);
  });
}

/// A backup with something of everything.
final BackupDocument _document = BackupDocument(
  createdAt: _madeAt,
  playlists: [
    for (var number = 1; number <= 12; number++)
      BackupPlaylist(name: 'List $number', createdAt: _madeAt, updatedAt: _madeAt, songs: const []),
  ],
  favourites: [
    for (var song = 0; song < 240; song++) BackupFavourite(song: song, addedAt: _madeAt),
  ],
  ratings: [
    for (var song = 0; song < 35; song++) BackupRating(song: song, stars: 4, ratedAt: _madeAt),
  ],
  notes: [
    for (var song = 0; song < 20; song++)
      BackupSongNote(song: song, words: 'Note $song', writtenAt: _madeAt),
  ],
  settings: const {EffectsStore.ownSoundsKey: <Object?>[]},
  ownProgressions: [
    OwnProgression(
      id: 'own-1',
      name: 'Loop 1',
      steps: const [OwnStep(1), OwnStep(2), OwnStep(3)],
      createdAt: _madeAt,
    ),
  ],
  analysis: BackupAnalysis(List.filled(1200, _AnalysedSong())),
  chords: BackupChords(List.filled(1200, _SongWithChords())),
);

/// A file from the computer.
final BackupDocument _results = BackupDocument(
  createdAt: _madeAt,
  analysis: BackupAnalysis(List.filled(1200, _AnalysedSong())),
  chords: BackupChords(List.filled(1200, _SongWithChords())),
);

class _AnalysedSong extends Fake implements BackupSongAnalysis {}

class _SongWithChords extends Fake implements BackupSongChords {}

/// What the restore of [_document] gave, with [_added] songs that got song analysis and chords, and
/// more missing songs than show at first.
class _Outcome extends Fake implements RestoreOutcome {
  _Outcome(this._added);

  final int _added;

  @override
  BackupDocument get restored => _document;

  @override
  RestoredCounts get shown => (favourites: 232, ratings: 31, notes: 17, tagFixes: 0);

  @override
  RestoreSkips get skips => RestoreSkips(
    playlistSongs: 14,
    favourites: 8,
    ratings: 4,
    notes: 3,
    tagFixes: 2,
    plays: 120,
    missingSongs: [
      for (var number = 1; number <= 12; number++)
        BackupSongKey(
          path: '/storage/emulated/0/Music/Song $number.mp3',
          relativePath: 'Music/',
          fileName: 'Song $number.mp3',
          title: 'Made-up song $number',
          artist: 'Test Artist',
          album: 'Test Album',
          durationMs: 180000,
        ),
    ],
  );

  @override
  List<int> get addedAnalysisMediaStoreIds => [for (var id = 1; id <= _added; id++) id];

  @override
  int get addedChordSongs => _added;
}
