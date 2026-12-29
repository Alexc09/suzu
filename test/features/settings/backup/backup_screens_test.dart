import 'dart:async';
import 'dart:io';
import 'dart:math' show max;
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/clock.dart' as core;
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/data/backup/backup_document.dart';
import 'package:music_player/data/chords/own_progression.dart';
import 'package:music_player/data/backup/backup_file_exception.dart';
import 'package:music_player/data/backup/backup_providers.dart';
import 'package:music_player/data/chords/chords_settings.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/lyrics/lyrics_settings.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/data/settings/backup_settings_store.dart';
import 'package:music_player/data/settings/effects_store.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/data/settings/settings_store.dart';
import 'package:music_player/data/sound/own_sound.dart';
import 'package:music_player/data/sound/own_sounds_codec.dart';
import 'package:music_player/features/settings/app_settings_view_model.dart';
import 'package:music_player/features/settings/backup/backup_file_picker.dart';
import 'package:music_player/features/settings/backup/backup_page.dart';
import 'package:music_player/features/settings/backup/backup_settings_group.dart';
import 'package:music_player/features/settings/backup/backup_view_model.dart';
import 'package:music_player/features/settings/backup/backup_widgets.dart';
import 'package:music_player/features/settings/backup/backup_wiring.dart';
import 'package:music_player/features/settings/backup/backup_wording.dart';
import 'package:music_player/features/settings/backup/restore_actions.dart';
import 'package:music_player/features/settings/backup/restore_page.dart';
import 'package:music_player/features/settings/backup/restore_sheets.dart';
import 'package:music_player/platform/backup_folder_service.dart';
import 'package:music_player/platform/fake_sound_service.dart';
import 'package:music_player/platform/fake_backup_folder_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/file_picker_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_restore_service.dart';

import '../../../core/ui_test_kit.dart';
import '../../../data/backup/backup_test_kit.dart'
    show encodeBackupZip, fullResult, resultsFileOf, seedPlaylist, temporaryFolderOfTest;
import '../../../data/backup/chords_backup_test.dart' show chordsRow;
import '../../../data/test_kit.dart';
import '../../analysis_fakes.dart';

const _folderUri = 'content://tree/primary%3AMusic%2FBackups';

class _FakeBackupFilePicker implements BackupFilePicker {
  /// What the user picks; null bytes are a file too big to be a backup.
  final List<({String name, Uint8List? bytes})> picks = [];
  Exception? error;
  int? lastMaxBytes;

  /// The copies made so far, and what happens right after one is made.
  final List<String> copyPaths = [];
  void Function(String path)? onCopied;
  final Directory _copies = temporaryFolderOfTest();

  @override
  Future<PickedBackupFile?> pick() async {
    if (picks.isEmpty && error == null) return null;
    final file = picks.isEmpty ? (name: 'a file', bytes: null) : picks.removeAt(0);
    if (error != null && error is! PickedFileUnreadableException) throw error!;
    return (
      name: file.name,
      address: 'content://picked/${file.name}',
      copy: ({required int maxBytes}) => _copy(file.bytes, maxBytes),
    );
  }

  Future<String?> _copy(Uint8List? bytes, int maxBytes) async {
    lastMaxBytes = maxBytes;
    if (error != null) throw error!;
    if (bytes == null) return null;
    final path = '${_copies.path}/copy${copyPaths.length}';
    File(path).writeAsBytesSync(bytes);
    copyPaths.add(path);
    onCopied?.call(path);
    return path;
  }
}

/// One phone for the screens: an in-memory database and settings file, a fake folder, picker
/// and clock (6 Dec 2026, 09:30).
class _Phone {
  _Phone({Map<String, Object?> settings = const {}}) : store = InMemorySettingsStore(settings);

  final AppDatabase db = inMemoryDatabase();
  final InMemorySettingsStore store;
  final FakeBackupFolderService folder = FakeBackupFolderService();
  final FakeSystemService system = FakeSystemService(
    folderToPick: const ExportFolder(
      treeUri: _folderUri,
      storageRoot: 'primary',
      relativePath: 'Music/Backups',
      label: 'Backups',
    ),
  );
  final _FakeBackupFilePicker picker = _FakeBackupFilePicker();
  final FakeSoundService sound = FakeSoundService();
  final Directory temporaryFolder = temporaryFolderOfTest();

  /// Thrown when a backup asks for [temporaryFolder].
  FileSystemException? temporaryFolderFailure;
  final FakeAnalysis analysis = FakeAnalysis();
  final core.FixedClock clock = core.FixedClock(DateTime(2026, 12, 6, 9, 30));

  List<Override> get overrides => [
    databaseProvider.overrideWithValue(db),
    sharedSettingsStoreProvider.overrideWithValue(store),
    backupFolderServiceProvider.overrideWithValue(folder),
    soundServiceProvider.overrideWithValue(sound),
    systemServiceProvider.overrideWithValue(system),
    backupFilePickerProvider.overrideWithValue(picker),
    songRestoreServiceProvider.overrideWithValue(const NoSongRestoreService()),
    core.clockProvider.overrideWithValue(clock),
    ...analysis.overrides,
    backupBackgroundRunnerProvider.overrideWithValue(<R>(work) async => await work()),
    backupTemporaryFolderProvider.overrideWithValue(
      () async => temporaryFolderFailure == null ? temporaryFolder : throw temporaryFolderFailure!,
    ),
  ];

  static const Map<String, Object?> withFolder = {
    BackupSettingsStore.folderUriKey: _folderUri,
    BackupSettingsStore.folderLabelKey: 'Backups',
  };
}

/// A backup zip made on another "phone": a playlist of one song this phone has and [goneTitles],
/// dark theme.
Future<Uint8List> _otherPhoneBackup([List<String> goneTitles = const ['Gone song']]) async {
  final other = _Phone(
    settings: {
      'themeMode': 'dark',
      'lyrics.onlineLookup': true,
      'chords.style': 'table',
      'chords.model': 'detailed',
    },
  );
  final container = ProviderContainer(overrides: other.overrides);
  final ids = await seedSongs(other.db, [
    scannedSong(1, title: 'First song'),
    for (final (index, title) in goneTitles.indexed)
      scannedSong(index + 2, title: title, artist: 'Nobody'),
  ]);
  await seedPlaylist(other.db, 'Evening', ids);
  final document = await container.read(backupServiceProvider).snapshot();
  container.dispose();
  await other.db.close();
  return encodeBackupZip(document);
}

void main() {
  late _Phone phone;
  late Uint8List backupBytes;

  setUp(() async {
    phone = _Phone(settings: _Phone.withFolder);
    backupBytes = await _otherPhoneBackup();
    // This phone has only the first song.
    await seedSongs(phone.db, [scannedSong(1, title: 'First song')]);
  });
  tearDown(() => phone.db.close());

  group('restore takes effect without a restart', () {
    test(
      'the theme and the lyrics switch follow the restored settings, and Undo puts them back',
      () async {
        final container = ProviderContainer(overrides: phone.overrides);
        addTearDown(container.dispose);
        container.listen(appSettingsProvider, (_, _) {});
        container.listen(lyricsSettingsProvider, (_, _) {});
        await pumpEventQueue();
        expect(container.read(appSettingsProvider).theme, AppThemeChoice.light);
        expect(container.read(lyricsSettingsProvider).isOnlineLookupOn, isFalse);

        final actions = container.read(restoreActionsProvider);
        phone.picker.picks.add((name: 'backup-2026-12-01-0300.zip', bytes: backupBytes));
        final opening = await actions.pickFile() as RestoreReady;
        final outcome = await actions.restore(opening.document);
        await pumpEventQueue();

        expect(container.read(appSettingsProvider).theme, AppThemeChoice.dark);
        expect(container.read(lyricsSettingsProvider).isOnlineLookupOn, isTrue);
        expect(outcome.skips.missingSongs.single.title, 'Gone song');
        // The backup folder setting of this phone stayed.
        expect(phone.store.saved[BackupSettingsStore.folderUriKey], _folderUri);

        await actions.undo(outcome);
        await pumpEventQueue();
        expect(container.read(appSettingsProvider).theme, AppThemeChoice.light);
        expect(container.read(lyricsSettingsProvider).isOnlineLookupOn, isFalse);
      },
    );

    test('a file too big for a backup is refused without reading it', () async {
      final container = ProviderContainer(overrides: phone.overrides);
      addTearDown(container.dispose);
      final actions = container.read(restoreActionsProvider);
      phone.picker.picks.add((name: 'film.mkv', bytes: null));
      final picked = await actions.pickFile();
      expect(picked, isA<RestoreWrongFile>());
      expect(phone.picker.lastMaxBytes, container.read(backupServiceProvider).maxFileBytes);
      // Not in the folder: reading it would give RestoreUnreadable.
      final opened = await actions.openFromFolder(
        FolderFile(name: 'huge.zip', sizeBytes: phone.picker.lastMaxBytes! + 1),
      );
      expect((opened as RestoreWrongFile).problem, BackupFileProblem.notABackup);
    });

    for (final isPicked in [false, true]) {
      final place = isPicked ? 'the user picks' : 'in the backup folder';
      group('the copy of a file $place is gone after', () {
        const name = 'backup-2026-12-01-0300.zip';
        List<String> copyPaths() => isPicked ? phone.picker.copyPaths : phone.folder.copyPaths;

        Future<RestoreOpening> open(Uint8List bytes) async {
          final container = ProviderContainer(overrides: phone.overrides);
          addTearDown(container.dispose);
          final actions = container.read(restoreActionsProvider);
          final RestoreOpening opening;
          if (isPicked) {
            phone.picker.picks.add((name: name, bytes: bytes));
            opening = (await actions.pickFile())!;
          } else {
            phone.folder.addFile(_folderUri, name, bytes);
            opening = await actions.openFromFolder(const FolderFile(name: name, sizeBytes: 0));
          }
          for (final path in copyPaths()) {
            expect(FileSystemEntity.typeSync(path), FileSystemEntityType.notFound);
          }
          return opening;
        }

        test('a backup that opens', () async {
          final opening = await open(backupBytes) as RestoreReady;
          // A picked file can have any name, so its time is the one inside it.
          expect(opening.madeAt, isPicked ? opening.document.createdAt : DateTime(2026, 12, 1, 3));
          expect(opening.document.playlists!.single.name, 'Evening');
          expect(copyPaths(), hasLength(1));
        });

        test('a damaged backup and a file that is no backup', () async {
          for (final (bytes, problem) in [
            (backupBytes.sublist(0, backupBytes.length - 1), BackupFileProblem.damaged),
            (Uint8List.fromList([1, 2, 3, 4, 5]), BackupFileProblem.notABackup),
          ]) {
            expect((await open(bytes) as RestoreWrongFile).problem, problem);
          }
          expect(copyPaths(), hasLength(2));
        });

        test('a copy that can’t be read', () async {
          void deleteCopy(String path) => File(path).deleteSync();
          phone.folder.onCopied = deleteCopy;
          phone.picker.onCopied = deleteCopy;
          expect((await open(backupBytes) as RestoreUnreadable).fileName, name);
          expect(copyPaths(), hasLength(1));
        });
      });
    }

    test('a file in the folder that is bigger than listed is refused, one that is gone is '
        'unreadable', () async {
      phone.folder.addFile(_folderUri, 'backup-2026-12-01-0300.zip', backupBytes);
      final container = ProviderContainer(
        overrides: [
          ...phone.overrides,
          tuningProvider.overrideWithValue(
            const Tuning(
              backup: BackupTuning(
                maxBackupMegabytes: 0,
                maxAnalysisMegabytes: 0,
                maxChordsMegabytes: 0,
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final actions = container.read(restoreActionsProvider);
      final opened = await actions.openFromFolder(
        const FolderFile(name: 'backup-2026-12-01-0300.zip', sizeBytes: 0),
      );
      expect((opened as RestoreWrongFile).problem, BackupFileProblem.notABackup);
      final gone = await actions.openFromFolder(const FolderFile(name: 'gone.zip', sizeBytes: 0));
      expect(gone, isA<RestoreUnreadable>());
    });

    test('so do the chord settings, with no default in between', () async {
      // Both phones have Detailed; only the style differs.
      phone.store.saved.addAll({'chords.style': 'cards', 'chords.model': 'detailed'});
      final container = ProviderContainer(overrides: phone.overrides);
      addTearDown(container.dispose);
      await container.read(chordsSettingsProvider.notifier).reloadSaved();
      final seen = <(ChordStyle, ChordModel)>[];
      container.listen(chordsSettingsProvider, (_, now) => seen.add((now.style, now.model)));

      final actions = container.read(restoreActionsProvider);
      phone.picker.picks.add((name: 'backup-2026-12-01-0300.zip', bytes: backupBytes));
      final opening = await actions.pickFile() as RestoreReady;
      final outcome = await actions.restore(opening.document);
      await actions.undo(outcome);

      // "Fast" in between would stop a running detailed analysis.
      expect(seen, [
        (ChordStyle.table, ChordModel.detailed),
        (ChordStyle.cards, ChordModel.detailed),
      ]);
    });
  });

  test(
    'an old backup with a theme and a colour theme restores as one theme and the switch',
    () async {
      // What an older version saved; this phone has the new keys.
      final other = _Phone(settings: {'themeMode': 'dark', 'colorTheme': 'candy'});
      final otherContainer = ProviderContainer(overrides: other.overrides);
      final document = await otherContainer.read(backupServiceProvider).snapshot();
      otherContainer.dispose();
      await other.db.close();

      final container = ProviderContainer(overrides: phone.overrides);
      addTearDown(container.dispose);
      final settings = container.read(appSettingsProvider.notifier);
      await settings.setTheme(AppThemeChoice.dark);
      await settings.setColoursFollowSong(false);
      (AppThemeChoice, bool) look() {
        final now = container.read(appSettingsProvider);
        return (now.theme, now.doColoursFollowSong);
      }

      final actions = container.read(restoreActionsProvider);
      phone.picker.picks.add((
        name: 'backup-2026-12-01-0300.zip',
        bytes: encodeBackupZip(document),
      ));
      final opening = await actions.pickFile() as RestoreReady;
      final outcome = await actions.restore(opening.document);
      await pumpEventQueue();
      expect(look(), (AppThemeChoice.candy, true));

      await actions.undo(outcome);
      await pumpEventQueue();
      expect(look(), (AppThemeChoice.dark, false));
    },
  );

  group('automatic backup', () {
    test('is made when due, by the app clock, and not again the same day', () async {
      await seedPlaylist(phone.db, 'Road trip', []);
      final container = ProviderContainer(overrides: phone.overrides);
      addTearDown(container.dispose);
      final viewModel = container.read(backupViewModelProvider.notifier);
      await viewModel.backUpIfDue();
      expect(phone.folder.filesByFolder[_folderUri]!.keys, ['backup-2026-12-06-0930.zip']);

      phone.clock.time = DateTime(2026, 12, 6, 22);
      await viewModel.backUpIfDue();
      expect(phone.folder.filesByFolder[_folderUri], hasLength(1));

      phone.clock.time = DateTime(2026, 12, 7, 8);
      await seedPlaylist(phone.db, 'Gym', []);
      await viewModel.backUpIfDue();
      expect(phone.folder.filesByFolder[_folderUri], hasLength(2));
    });

    test(
      'never opens the folder picker, and a folder that is gone shows the failed state',
      () async {
        final noFolder = _Phone();
        final container = ProviderContainer(overrides: noFolder.overrides);
        addTearDown(() async {
          container.dispose();
          await noFolder.db.close();
        });
        await container.read(backupViewModelProvider.notifier).backUpIfDue();
        expect(noFolder.system.pickRequests, isEmpty);

        final withFolder = ProviderContainer(overrides: phone.overrides);
        addTearDown(withFolder.dispose);
        await seedPlaylist(phone.db, 'Road trip', []);
        phone.folder.unavailableFolders.add(_folderUri);
        await withFolder.read(backupViewModelProvider.notifier).backUpIfDue();
        expect(withFolder.read(backupViewModelProvider).hasFailed, isTrue);
        expect(withFolder.read(backupViewModelProvider).hasLastBackupFailed, isTrue);
      },
    );
  });

  group('screens', () {
    setUpAll(loadAppFonts);

    Future<void> show(
      WidgetTester tester,
      Widget page, {
      Brightness brightness = Brightness.light,
      double textScale = 1,
    }) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: phone.overrides,
          child: themedApp(page, brightness: brightness, textScale: textScale),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Backup page: no backups yet, then Back up now lists the new one', (tester) async {
      await seedPlaylist(phone.db, 'Road trip', []);
      await show(tester, const BackupPage());
      expect(find.text('No backups yet'), findsOneWidget);
      expect(
        find.text(
          'The app makes the first one by itself once you have a playlist, a favourite or a rating.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Once a day, also while the app is closed. The last 10 backups are kept.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Back up now'));
      await tester.pumpAndSettle();
      expect(find.text('Backed up to Backups/backup-2026-12-06-0930.zip'), findsOneWidget);
      expect(find.text('Your playlists and settings are backed up'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Today, 9:30 AM'), 200);
      // The phone's clock is on 12-hour time here (the test default), like the S23 in review
      // R2-F06; Settings › Rescan says "Checked at 2:29 PM." the same way.
      expect(find.text('Today, 9:30 AM'), findsOneWidget);
    });

    testWidgets('Back up now: nothing of the user\'s, then nothing changed, writes no file', (
      tester,
    ) async {
      await show(tester, const BackupPage());
      await tester.tap(find.text('Back up now'));
      await tester.pumpAndSettle();
      expect(
        find.text('Nothing to back up yet. Make a playlist, add a favourite or rate a song first.'),
        findsOneWidget,
      );
      expect(phone.folder.filesByFolder[_folderUri], anyOf(isNull, isEmpty));
      expect(find.text('No backups yet'), findsOneWidget);
      expect(find.text('The last backup failed'), findsNothing);

      await seedPlaylist(phone.db, 'Road trip', []);
      await tester.tap(find.text('Back up now'));
      await tester.pumpAndSettle();
      expect(find.text('Backed up to Backups/backup-2026-12-06-0930.zip'), findsOneWidget);

      phone.clock.time = DateTime(2026, 12, 6, 10);
      ScaffoldMessenger.of(tester.element(find.byType(BackupPage))).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Back up now'), 200);
      await tester.ensureVisible(find.text('Back up now'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back up now'));
      await tester.pumpAndSettle();
      expect(
        find.text('Nothing changed since the last backup, so no new file was needed.'),
        findsOneWidget,
      );
      expect(phone.folder.filesByFolder[_folderUri]!.keys, ['backup-2026-12-06-0930.zip']);
      // The page still says the last backup is the one file, made at 9:30, and nothing failed.
      await tester.scrollUntilVisible(find.text('Your playlists and settings are backed up'), -200);
      expect(find.textContaining('Last backup: today, 9:30 AM'), findsOneWidget);
    });

    testWidgets('Backup page: without a folder the card and the row ask for one', (tester) async {
      addTearDown(phone.db.close);
      phone = _Phone();
      await show(tester, const BackupPage());
      expect(
        find.text('Choose a folder on this phone first. Your backups are saved there.'),
        findsOneWidget,
      );
      expect(find.text('Starts when you choose a folder'), findsOneWidget);
      expect(find.text('No folder chosen yet'), findsOneWidget);
      expect(find.text('Back up now'), findsNothing);

      await tester.tap(find.text('Back up automatically'));
      await tester.pumpAndSettle();
      expect(find.text('Off'), findsOneWidget);

      await tester.tap(find.text('Choose folder'));
      await tester.pumpAndSettle();
      expect(find.text('Backups go to Backups'), findsOneWidget);
      expect(find.text('Off. Use “Back up now” to make one.'), findsOneWidget);
    });

    testWidgets('Backup page: every week, and another folder', (tester) async {
      await show(tester, const BackupPage());
      await tester.tap(find.text('Every week'));
      await tester.pumpAndSettle();
      expect(
        find.text('Once a week, also while the app is closed. The last 10 backups are kept.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(find.text('New backups go to Backups. Old ones stay where they are.'), findsOneWidget);
    });

    testWidgets('Backup page: a new folder after a failed backup gets one at once', (tester) async {
      await seedPlaylist(phone.db, 'Road trip', []);
      phone.store.saved[BackupSettingsStore.lastFailedAtKey] = '2026-12-06T01:00:00.000Z';
      await show(tester, const BackupPage());
      await tester.tap(find.text('Choose folder'));
      await tester.pumpAndSettle();
      expect(find.text('Backed up to Backups/backup-2026-12-06-0930.zip'), findsOneWidget);
    });

    testWidgets('Backup page: times follow a phone set to 24-hour time', (tester) async {
      tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
      addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
      await show(tester, const RestorePage());
      expect(find.text('Yesterday, 03:00'), findsOneWidget);
    });

    testWidgets('Backup page: a folder that is gone shows the failed card', (tester) async {
      phone.folder.unavailableFolders.add(_folderUri);
      await show(tester, const BackupPage());
      expect(find.text('The last backup failed'), findsOneWidget);
      expect(find.text('Can’t save here'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('Back up now on a phone that is full says that the backup failed', (tester) async {
      await seedPlaylist(phone.db, 'Road trip', []);
      await show(tester, const BackupPage());
      // The temporary files of a backup can't be written, as on a full phone.
      phone.temporaryFolderFailure = const FileSystemException(
        'writeFrom failed',
        'backup.json',
        OSError('No space left on device', 28),
      );
      await tester.tap(find.text('Back up now'));
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t back up. The app can’t save to Backups.'), findsOneWidget);
      expect(find.text('The last backup failed'), findsOneWidget);
      expect(phone.folder.filesByFolder[_folderUri], anyOf(isNull, isEmpty));
      expect(phone.store.saved[BackupSettingsStore.lastFailedAtKey], isNotNull);

      phone.temporaryFolderFailure = null;
      ScaffoldMessenger.of(tester.element(find.byType(BackupPage))).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Backed up to Backups/backup-2026-12-06-0930.zip'), findsOneWidget);
      expect(find.text('The last backup failed'), findsNothing);
    });

    testWidgets('Backup page: the failed card’s Choose folder button is red, 44 high', (
      tester,
    ) async {
      phone.folder.unavailableFolders.add(_folderUri);
      await show(tester, const BackupPage());
      final button = find.widgetWithText(FilledButton, 'Choose folder');
      final style = tester.widget<FilledButton>(button).style!;
      final colors = Theme.of(tester.element(button)).colorScheme;
      expect(style.backgroundColor?.resolve({}), colors.error);
      expect(style.foregroundColor?.resolve({}), colors.onError);
      expect(style.minimumSize?.resolve({})?.height, 44);
    });

    testWidgets('Settings row says when the last backup failed', (tester) async {
      phone.store.saved[BackupSettingsStore.lastFailedAtKey] = '2026-12-06T01:00:00.000Z';
      await show(tester, const BackupSettingsGroup());
      expect(find.textContaining('Last backup failed. Tap to fix.'), findsOneWidget);
      expect(find.text('To a folder you can see'), findsNothing);
    });

    testWidgets('Restore page: the empty state offers a file', (tester) async {
      await show(tester, const RestorePage());
      expect(find.text('No backups in Backups'), findsOneWidget);
      expect(find.text('Choose a backup file…'), findsOneWidget);
    });

    testWidgets('Restore page: without a folder, choose the folder or one file', (tester) async {
      addTearDown(phone.db.close);
      phone = _Phone();
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
      await show(tester, const RestorePage());
      expect(find.text('No backup folder chosen yet'), findsOneWidget);
      expect(find.text('Choose a backup file…'), findsOneWidget);
      await tester.tap(find.text('Choose folder'));
      await tester.pumpAndSettle();
      expect(find.text('Showing the backups in Backups'), findsOneWidget);
      expect(find.text('Yesterday, 3:00 AM'), findsOneWidget);
    });

    testWidgets('Restore page: a folder that can’t be opened', (tester) async {
      phone.folder.unavailableFolders.add(_folderUri);
      await show(tester, const RestorePage());
      expect(find.text('The app can’t open Backups'), findsOneWidget);
      expect(find.text('Choose a backup file instead.'), findsOneWidget);
      phone.folder.unavailableFolders.clear();
      await tester.tap(find.text('Change folder'));
      await tester.pumpAndSettle();
      expect(find.text('No backups in Backups'), findsOneWidget);
    });

    for (final (count, shownFirst) in [(5, 5), (12, 3)]) {
      testWidgets('Restore done: $count missing songs, $shownFirst at first', (tester) async {
        final bytes = (await tester.runAsync(
          () => _otherPhoneBackup([for (var i = 1; i <= count; i++) 'Missing $i']),
        ))!;
        phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', bytes);
        await show(tester, const RestorePage());
        await tester.tap(find.text('Yesterday, 3:00 AM'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restore'));
        await tester.pumpAndSettle();
        final rows = find.textContaining('Missing ', skipOffstage: false);
        expect(rows, findsNWidgets(shownFirst));
        final showAll = find.text('Show all $count', skipOffstage: false);
        expect(showAll, shownFirst < count ? findsOneWidget : findsNothing);
        if (shownFirst == count) return;
        await tester.ensureVisible(showAll);
        await tester.pumpAndSettle();
        await tester.tap(showAll);
        await tester.pumpAndSettle();
        expect(rows, findsNWidgets(count));
        expect(showAll, findsNothing);
      });
    }

    for (final isPageGone in [false, true]) {
      testWidgets('restoring can’t be hidden, and its result shows (page gone: $isPageGone)', (
        tester,
      ) async {
        // Something of the user's, so the copy "Before restore" is written (and waits).
        await seedPlaylist(phone.db, 'Mine', []);
        phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
        await show(tester, const RestorePage());
        await tester.tap(find.text('Yesterday, 3:00 AM'));
        await tester.pumpAndSettle();
        final gate = phone.folder.writeGate = Completer<void>();
        await tester.tap(find.text('Restore'));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Restoring…'), findsOneWidget);
        await tester.tapAt(const Offset(20, 20));
        await tester.pump(const Duration(seconds: 1));
        await tester.fling(find.text('Restore this backup?'), const Offset(0, 500), 3000);
        await tester.pump(const Duration(seconds: 1));
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Restoring…'), findsOneWidget);
        if (isPageGone) {
          final page = tester.element(find.byType(RestorePage));
          final navigator = Navigator.of(page);
          final route = ModalRoute.of(page)!;
          navigator.replaceRouteBelow(
            anchorRoute: ModalRoute.of(tester.element(find.text('Restoring…')))!,
            newRoute: MaterialPageRoute<void>(builder: (_) => const Scaffold()),
          );
          await tester.pump();
          expect(route.isActive, isFalse);
        }
        gate.complete();
        await tester.pumpAndSettle();
        expect(find.text('Backup restored'), findsOneWidget);
        expect(find.text('Undo restore'), findsOneWidget);
      });
    }

    testWidgets('restore from the folder: confirm, done with what was left out, then Undo', (
      tester,
    ) async {
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
      await show(tester, const RestorePage());
      await tester.tap(find.text('Yesterday, 3:00 AM'));
      await tester.pumpAndSettle();
      expect(find.text('Restore this backup?'), findsOneWidget);
      expect(find.text('Yesterday, 3:00 AM · backup-2026-12-05-0300.zip'), findsOneWidget);
      expect(find.textContaining('This replaces your current playlists'), findsOneWidget);

      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Backup restored'), findsOneWidget);
      expect(find.text('From yesterday, 3:00 AM · backup-2026-12-05-0300.zip'), findsOneWidget);
      expect(find.text('Not on this phone'), findsOneWidget);
      expect(find.text('Gone song · Nobody'), findsOneWidget);
      expect(await phone.db.select(phone.db.playlists).get(), hasLength(1));
      expect(find.textContaining('Your choice of music folders isn’t in a backup'), findsOneWidget);

      await tester.tap(find.text('Undo restore'));
      await tester.pumpAndSettle();
      expect(find.text('Back to how things were before the restore'), findsOneWidget);
      expect(await phone.db.select(phone.db.playlists).get(), isEmpty);
    });

    testWidgets('an Undo restore that fails says so', (tester) async {
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
      await show(tester, const RestorePage());
      await tester.tap(find.text('Yesterday, 3:00 AM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      await phone.db.customStatement(
        "CREATE TRIGGER broken BEFORE DELETE ON playlists BEGIN SELECT RAISE(ABORT, 'broken'); END",
      );

      await tester.tap(find.text('Undo restore'));
      await tester.pumpAndSettle();
      expect(find.text('Couldn’t undo the restore'), findsOneWidget);
      expect(find.textContaining('Back to how things were'), findsNothing);
      expect(await phone.db.select(phone.db.playlists).get(), hasLength(1));
    });

    testWidgets('Song analysis: on the Backup page, the restore sheet and What came back', (
      tester,
    ) async {
      Finder row(String value) => find.descendant(
        of: find.ancestor(of: find.text('Song analysis'), matching: find.byType(BackupCountRow)),
        matching: find.text(value),
      );
      final other = _Phone(settings: _Phone.withFolder);
      addTearDown(other.db.close);
      final bytes = (await tester.runAsync(() async {
        for (final id in await seedSongs(other.db, [
          scannedSong(1, title: 'First song'),
          scannedSong(2),
        ])) {
          await other.db.into(other.db.songAnalysis).insert(fullResult(id));
        }
        final container = ProviderContainer(overrides: other.overrides);
        await container.read(backupServiceProvider).backUpNow();
        container.dispose();
        return other.folder.filesByFolder[_folderUri]!.values.single.bytes;
      }))!;
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', bytes);

      await show(tester, const BackupPage());
      expect(row('None yet'), findsOneWidget);

      Future<void> restore() async {
        await tester.scrollUntilVisible(find.text('Yesterday, 3:00 AM'), 200);
        await tester.ensureVisible(find.text('Yesterday, 3:00 AM'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Yesterday, 3:00 AM'));
        await tester.pumpAndSettle();
        expect(row('2 songs'), findsOneWidget);
        expect(row('Added to songs that aren’t analysed on this phone yet'), findsOneWidget);
        await tester.ensureVisible(find.text('Restore'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restore'));
        await tester.pumpAndSettle();
        expect(find.text('What came back'), findsOneWidget);
      }

      Future<void> undo() async {
        await tester.tap(find.text('Undo restore'));
        await tester.pumpAndSettle();
      }

      // This phone has one of them. The other is not listed as missing.
      await restore();
      expect(row('The others are already analysed, changed or not on this phone'), findsOneWidget);
      expect(find.text('Not on this phone'), findsNothing);
      expect(phone.analysis.restored, [
        [1],
      ]);
      await undo();
      expect(find.text('Back to how things were. The song analysis stays.'), findsOneWidget);
      expect(row('1 song'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // It has its results now, so a second restore adds none.
      await restore();
      expect(row('0 songs'), findsOneWidget);
      expect(row('The songs are already analysed, changed or not on this phone'), findsOneWidget);
      await undo();
      expect(find.text('Back to how things were before the restore'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // With both songs here and no results, all come back.
      await phone.db.delete(phone.db.songAnalysis).go();
      await seedSongs(phone.db, [scannedSong(2)]);
      await restore();
      expect(
        find.descendant(of: find.byType(RestoreDoneSheet), matching: row('2 songs')),
        findsOneWidget,
      );
      expect(find.textContaining('already analysed'), findsNothing);
    });

    testWidgets('What came back counts what the app shows: a song in the trash keeps its heart, '
        'stars and tag fix for later', (tester) async {
      Finder done(String name, String value) => find.descendant(
        of: find.descendant(
          of: find.byType(RestoreDoneSheet),
          matching: find.ancestor(of: find.text(name), matching: find.byType(BackupCountRow)),
        ),
        matching: find.text(value),
      );
      final now = DateTime.utc(2026, 12, 5);
      final db = phone.db;
      late final int trashed;
      await tester.runAsync(() async {
        final ids = await seedSongs(db, [for (var i = 11; i <= 13; i++) scannedSong(i)]);
        trashed = ids.last;
        for (final id in ids) {
          await db.favouriteQueries.addFavourite(id, now);
          await db.favouriteQueries.setRating(id, 4, now);
          await db
              .into(db.labelFixes)
              .insert(
                LabelFixesCompanion.insert(
                  songId: Value(id),
                  field: LabelField.style,
                  action: LabelFixAction.remove,
                  value: const Value('Pop'),
                  createdAt: now,
                ),
              );
        }
        final container = ProviderContainer(overrides: phone.overrides);
        await container.read(backupServiceProvider).backUpNow();
        container.dispose();
        await markMissing(db, [trashed]);
      });
      final backup = phone.folder.filesByFolder[_folderUri]!.values.single;
      phone.folder.filesByFolder[_folderUri]!.clear();
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backup.bytes);

      await show(tester, const BackupPage());
      await tester.scrollUntilVisible(find.text('Yesterday, 3:00 AM'), 200);
      await tester.ensureVisible(find.text('Yesterday, 3:00 AM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yesterday, 3:00 AM'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Restore'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();

      expect(done('Favourites', '2'), findsOneWidget);
      expect(done('Ratings', '2'), findsOneWidget);
      expect(done('Tag fixes', '2'), findsOneWidget);
      expect(find.text('Not on this phone'), findsNothing);
      // Nothing is lost: out of the trash, the song has it all again.
      await tester.runAsync(() async {
        await db.songQueries.setSongsMissing([trashed], isMissing: false);
        final favourites = await db.favouriteQueries.watchFavouriteSongIds().first;
        expect(favourites, hasLength(3));
        expect(favourites, contains(trashed));
        expect(await db.select(db.ratings).get(), hasLength(3));
        expect(await db.select(db.labelFixes).get(), hasLength(3));
      });
    });

    testWidgets('Chords: on the Backup page, the restore sheet, What came back and Undo', (
      tester,
    ) async {
      Finder row(String value) => find.descendant(
        of: find.ancestor(of: find.text('Chords'), matching: find.byType(BackupCountRow)),
        matching: find.text(value),
      );
      Finder done(String value) =>
          find.descendant(of: find.byType(RestoreDoneSheet), matching: row(value));
      // This phone has only the first song.
      await phone.db.close();
      phone = _Phone(settings: _Phone.withFolder);
      await seedSongs(phone.db, [scannedSong(1, title: 'First song')]);
      final other = _Phone(settings: _Phone.withFolder);
      addTearDown(other.db.close);
      final bytes = (await tester.runAsync(() async {
        final ids = await seedSongs(other.db, [
          scannedSong(1, title: 'First song'),
          scannedSong(2),
        ]);
        await other.db.into(other.db.songAnalysis).insert(fullResult(ids[0]));
        for (final (songId, model) in [
          (ids[0], ChordModel.fast),
          (ids[0], ChordModel.detailed),
          (ids[1], ChordModel.fast),
        ]) {
          await other.db.into(other.db.songChordResults).insert(chordsRow(songId, model));
        }
        final container = ProviderContainer(overrides: other.overrides);
        await container.read(backupServiceProvider).backUpNow();
        container.dispose();
        return other.folder.filesByFolder[_folderUri]!.values.single.bytes;
      }))!;
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', bytes);

      await show(tester, const BackupPage());
      expect(row('None yet'), findsOneWidget);
      // After Song analysis.
      expect(
        tester.getTopLeft(find.text('Chords')).dy,
        greaterThan(tester.getTopLeft(find.text('Song analysis')).dy),
      );

      Future<void> restore() async {
        await tester.scrollUntilVisible(find.text('Yesterday, 3:00 AM'), 200);
        await tester.ensureVisible(find.text('Yesterday, 3:00 AM'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Yesterday, 3:00 AM'));
        await tester.pumpAndSettle();
        Finder asked(String value) =>
            find.descendant(of: find.byType(RestoreConfirmSheet), matching: row(value));
        expect(asked('2 songs'), findsOneWidget, reason: 'songs, not results');
        expect(asked('Added to songs that have no chords on this phone yet'), findsOneWidget);
        await tester.ensureVisible(find.text('Restore'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restore'));
        await tester.pumpAndSettle();
        expect(find.text('What came back'), findsOneWidget);
      }

      Future<void> undo() async {
        await tester.ensureVisible(find.text('Undo restore'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Undo restore'));
        await tester.pumpAndSettle();
      }

      // The first song gets its analysis and its chords; the second isn't on this phone.
      await restore();
      expect(done('1 song'), findsOneWidget);
      expect(done('The others already have chords on this phone, or aren’t on it'), findsOneWidget);
      await undo();
      expect(
        find.text('Back to how things were. The song analysis and the chords stay.'),
        findsOneWidget,
      );
      expect(row('1 song'), findsOneWidget, reason: 'the Backup page counts them now');
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // Nothing is missing now.
      await restore();
      expect(done('0 songs'), findsOneWidget);
      expect(
        done('These songs already have chords on this phone, or aren’t on it'),
        findsOneWidget,
      );
      await undo();
      expect(find.text('Back to how things were before the restore'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // Both songs here without chords, and the analysis already here: only chords come back.
      await phone.db.delete(phone.db.songChordResults).go();
      await seedSongs(phone.db, [scannedSong(2)]);
      await restore();
      expect(done('2 songs'), findsOneWidget);
      expect(find.textContaining('already have chords'), findsNothing);
      await undo();
      expect(find.text('Back to how things were. The chords stay.'), findsOneWidget);
    });

    for (final (textScale, isBelow) in [(1.0, false), (2.0, true)]) {
      testWidgets('a count ${isBelow ? 'below' : 'beside'} its words at text size $textScale', (
        tester,
      ) async {
        await show(
          tester,
          const Center(
            child: SizedBox(
              width: 328,
              child: BackupCountRow(
                icon: Icons.star,
                label: 'Song analysis',
                value: '628 songs',
                note: 'Added to songs that aren’t analysed on this phone yet',
              ),
            ),
          ),
          textScale: textScale,
        );
        final label = tester.getRect(find.text('Song analysis'));
        final value = tester.getRect(find.text('628 songs'));
        expect(value.top >= label.bottom, isBelow);
        if (!isBelow) {
          final card = tester.getRect(find.byType(BackupCountRow));
          expect(value.right, closeTo(card.right - 16, 1));
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Your sounds: on the Backup page, the restore sheet, What came back and Undo', (
      tester,
    ) async {
      List<Object?> sounds(int count) => ownSoundsToJson(
        OwnSounds(
          all: [
            for (var number = 1; number <= count; number++)
              OwnSound(
                id: '${OwnSound.idStart}$number',
                name: 'Sound $number',
                content: const SoundContent(effects: SoundEffects(reverb: 30)),
              ),
          ],
        ),
      );
      Finder row(String value, {Type? inside}) {
        final text = find.descendant(
          of: find.ancestor(of: find.text('Your sounds'), matching: find.byType(BackupCountRow)),
          matching: find.text(value),
        );
        return inside == null ? text : find.descendant(of: find.byType(inside), matching: text);
      }

      Future<void> open(String when) async {
        await tester.scrollUntilVisible(find.text(when), 200);
        await tester.ensureVisible(find.text(when));
        await tester.pumpAndSettle();
        await tester.tap(find.text(when));
        await tester.pumpAndSettle();
      }

      Future<void> restore() async {
        await tester.ensureVisible(find.text('Restore'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restore'));
        await tester.pumpAndSettle();
        expect(find.text('What came back'), findsOneWidget);
      }

      phone.store.saved = {..._Phone.withFolder, EffectsStore.ownSoundsKey: sounds(1)};
      for (final (name, settings) in [
        ('backup-2026-12-05-0300.zip', {EffectsStore.ownSoundsKey: sounds(3)}),
        ('backup-2026-12-05-0200.zip', {EffectsStore.ownSoundsKey: sounds(0)}),
        ('backup-2026-12-05-0100.zip', {'themeMode': 'dark'}),
      ]) {
        final document = BackupDocument(createdAt: DateTime.utc(2026, 12, 5), settings: settings);
        phone.folder.addFile(_folderUri, name, encodeBackupZip(document));
      }
      await show(tester, const BackupPage());
      expect(row('1 sound'), findsOneWidget);
      expect(row('Your own sounds in EQ & FX'), findsOneWidget);
      final labels = [
        for (final row in tester.widgetList<BackupCountRow>(find.byType(BackupCountRow))) row.label,
      ];
      expect(labels.indexOf('Your sounds'), labels.indexOf('Settings') + 1);

      await open('Yesterday, 3:00 AM');
      expect(row('3 sounds', inside: RestoreConfirmSheet), findsOneWidget);
      expect(find.textContaining('settings and own sounds in EQ & FX.'), findsOneWidget);
      await restore();
      expect(row('3 sounds', inside: RestoreDoneSheet), findsOneWidget);
      await tester.tap(find.text('Undo restore'));
      await tester.pumpAndSettle();
      expect(row('1 sound'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 10));

      // A backup from before Your sounds says nothing about them, and they stay.
      await open('Yesterday, 1:00 AM');
      expect(
        find.descendant(of: find.byType(RestoreConfirmSheet), matching: find.text('Your sounds')),
        findsNothing,
      );
      expect(find.textContaining('tag fixes and settings.'), findsOneWidget);
      await restore();
      expect(
        find.descendant(of: find.byType(RestoreDoneSheet), matching: find.text('Your sounds')),
        findsNothing,
      );
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(row('1 sound'), findsOneWidget);

      await open('Yesterday, 2:00 AM');
      expect(row('None', inside: RestoreConfirmSheet), findsOneWidget);
      expect(find.textContaining('settings and own sounds in EQ & FX.'), findsOneWidget);
      await restore();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(row('None'), findsOneWidget);
    });

    testWidgets('own chord progressions: counted, None without any, and named in the warning', (
      tester,
    ) async {
      OwnProgression own(int number) => OwnProgression(
        id: 'own-$number',
        name: 'Loop $number',
        steps: const [OwnStep(1), OwnStep(2), OwnStep(3)],
        createdAt: DateTime.utc(2026, 12, number),
      );
      phone.store.saved = {..._Phone.withFolder};
      for (final (name, count) in [
        ('backup-2026-12-05-0300.zip', 2),
        ('backup-2026-12-05-0200.zip', 1),
        ('backup-2026-12-05-0100.zip', 0),
      ]) {
        final document = BackupDocument(
          createdAt: DateTime.utc(2026, 12, 5),
          settings: const {EffectsStore.ownSoundsKey: <Object?>[]},
          ownProgressions: [for (var number = 1; number <= count; number++) own(number)],
        );
        phone.folder.addFile(_folderUri, name, encodeBackupZip(document));
      }
      Finder label(Type inside) =>
          find.descendant(of: find.byType(inside), matching: find.text('Your chord progressions'));
      Finder count(Type inside, String value) => find.descendant(
        of: find.ancestor(of: label(inside), matching: find.byType(BackupCountRow)),
        matching: find.text(value),
      );
      Future<void> open(String when) async {
        await tester.scrollUntilVisible(find.text(when), 200);
        await tester.ensureVisible(find.text(when));
        await tester.pumpAndSettle();
        await tester.tap(find.text(when));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(
            'settings, own sounds in EQ & FX and own chord progressions.',
            findRichText: true,
          ),
          findsOneWidget,
        );
      }

      await show(tester, const BackupPage());
      expect(label(BackupPage), findsOneWidget);
      expect(count(BackupPage, 'None'), findsOneWidget);
      for (final (made, value) in [
        ('Yesterday, 1:00 AM', 'None'),
        ('Yesterday, 2:00 AM', '1 progression'),
      ]) {
        await open(made);
        expect(label(RestoreConfirmSheet), findsOneWidget);
        expect(count(RestoreConfirmSheet, value), findsOneWidget);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
      }
      await open('Yesterday, 3:00 AM');
      expect(label(RestoreConfirmSheet), findsOneWidget);
      expect(count(RestoreConfirmSheet, '2 progressions'), findsOneWidget);
      await tester.ensureVisible(find.text('Restore'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(count(RestoreDoneSheet, '2 progressions'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(label(BackupPage), findsOneWidget);
      expect(count(BackupPage, '2 progressions'), findsOneWidget);
    });

    testWidgets('a backup from before own chord progressions has no row for them: the ones on the '
        'phone stay', (tester) async {
      phone.store.saved = {..._Phone.withFolder};
      phone.folder.addFile(
        _folderUri,
        'backup-2026-12-05-0300.zip',
        encodeBackupZip(BackupDocument(createdAt: DateTime.utc(2026, 12, 5), settings: const {})),
      );
      await show(tester, const BackupPage());
      await tester.scrollUntilVisible(find.text('Yesterday, 3:00 AM'), 200);
      await tester.ensureVisible(find.text('Yesterday, 3:00 AM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yesterday, 3:00 AM'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(RestoreConfirmSheet),
          matching: find.text('Your chord progressions'),
        ),
        findsNothing,
      );
    });

    testWidgets('Notes on songs: counted after the chord progressions, named in the warning, and '
        'among what was left out', (tester) async {
      Finder label(Type inside) =>
          find.descendant(of: find.byType(inside), matching: find.text('Notes on songs'));
      Finder counts(Type inside, String value) => find.descendant(
        of: find.ancestor(of: label(inside), matching: find.byType(BackupCountRow)),
        matching: find.text(value),
      );
      final warning = find.textContaining('favourites, ratings, notes, tag', findRichText: true);
      Future<void> open(String when) async {
        await tester.scrollUntilVisible(find.text(when), 200);
        await tester.ensureVisible(find.text(when));
        await tester.pumpAndSettle();
        await tester.tap(find.text(when));
        await tester.pumpAndSettle();
      }

      final at = DateTime.utc(2026, 12, 5);
      BackupSongKey key(int number, String title) => BackupSongKey(
        path: scannedSong(number).path,
        relativePath: scannedSong(number).relativePath,
        fileName: scannedSong(number).fileName,
        title: title,
        artist: scannedSong(number).artist,
        album: scannedSong(number).album,
        durationMs: scannedSong(number).durationMs,
      );
      for (final (name, notes) in [
        (
          'backup-2026-12-05-0300.zip',
          [
            for (var song = 0; song < 2; song++)
              BackupSongNote(song: song, words: 'a', writtenAt: at),
          ],
        ),
        ('backup-2026-12-05-0200.zip', null),
      ]) {
        final document = BackupDocument(
          createdAt: at,
          songs: [key(1, 'First song'), key(2, 'Gone song')],
          settings: const {EffectsStore.ownSoundsKey: <Object?>[]},
          ownProgressions: const [],
          notes: notes,
        );
        phone.folder.addFile(_folderUri, name, encodeBackupZip(document));
      }

      await show(tester, const BackupPage());
      expect(counts(BackupPage, 'None'), findsOneWidget);
      expect(
        tester.getTopLeft(label(BackupPage)).dy,
        greaterThan(tester.getTopLeft(find.text('Your chord progressions')).dy),
      );
      await open('Yesterday, 2:00 AM');
      expect(label(RestoreConfirmSheet), findsNothing, reason: 'from before notes');
      expect(warning, findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await open('Yesterday, 3:00 AM');
      expect(counts(RestoreConfirmSheet, '2 notes'), findsOneWidget);
      expect(warning, findsOneWidget);
      await tester.ensureVisible(find.text('Restore'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(counts(RestoreDoneSheet, '1 note'), findsOneWidget);
      expect(counts(RestoreDoneSheet, '1'), findsOneWidget, reason: 'the one left out');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(counts(BackupPage, '1 note'), findsOneWidget);
    });

    testWidgets('a backup without settings says nothing about the music folders', (tester) async {
      phone.folder.addFile(
        _folderUri,
        'backup-2026-12-05-0300.zip',
        encodeBackupZip(BackupDocument(createdAt: DateTime.utc(2026, 12, 5), playlists: const [])),
      );
      await show(tester, const RestorePage());
      await tester.tap(find.text('Yesterday, 3:00 AM'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Your music files were not touched.'), findsOneWidget);
      expect(find.textContaining('music folders'), findsNothing);
    });

    testWidgets('a backup without AI results shows no Song analysis row', (tester) async {
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
      await show(tester, const RestorePage());
      await tester.tap(find.text('Yesterday, 3:00 AM'));
      await tester.pumpAndSettle();
      expect(find.text('Song analysis'), findsNothing);
      expect(find.text('Chords'), findsNothing);
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(find.text('What came back'), findsOneWidget);
      expect(find.text('Song analysis'), findsNothing);
      expect(find.text('Chords'), findsNothing);
    });

    test('sizes: KB below 1 MB, then MB with one decimal', () {
      final l10n = AppLocalizationsEn();
      expect(backupSize(l10n, 10), '1\u00a0KB');
      expect(backupSize(l10n, 1023 * 1024), '1023\u00a0KB');
      expect(backupSize(l10n, 4 * 1024 * 1024 - 100000), '3.9\u00a0MB');
    });

    testWidgets('the copy saved before a restore is labelled, and "1 KB" stays together', (
      tester,
    ) async {
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
      phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300-before-restore.zip', backupBytes);
      await show(tester, const RestorePage());
      expect(find.text('Yesterday, 3:00 AM · Before restore'), findsOneWidget);
      expect(find.text('Yesterday, 3:00 AM'), findsOneWidget);
      expect(find.textContaining('backup-2026-12-05-0300.zip ·\u00a0'), findsOneWidget);
      expect(find.textContaining('\u00a0KB'), findsNWidgets(2));
    });

    testWidgets('a file that is not a backup changes nothing; Choose another picks again', (
      tester,
    ) async {
      phone.picker.picks
        ..add((name: 'Road photos.zip', bytes: Uint8List.fromList([1, 2, 3, 4, 5])))
        ..add((name: 'backup-2026-11-28-0300.zip', bytes: backupBytes));
      await show(tester, const RestorePage());
      await tester.tap(find.text('Choose a backup file…'));
      await tester.pumpAndSettle();
      expect(find.text('This isn’t a backup from this app'), findsOneWidget);
      expect(find.text('Nothing was changed'), findsOneWidget);

      await tester.tap(find.text('Choose another'));
      await tester.pumpAndSettle();
      expect(find.text('Restore this backup?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await phone.db.select(phone.db.playlists).get(), isEmpty);
    });

    for (final (error, message) in [
      (
        const PickedFileUnreadableException('holiday.zip', 'no space left'),
        'Couldn’t open holiday.zip. Try again.',
      ),
      (
        PickedFileUnreadableException('holiday.zip', PlatformException(code: 'phone-full')),
        'Your phone is full now. Make some room first.',
      ),
      (PlatformException(code: 'explorer_not_found'), 'Couldn’t open this file.'),
    ]) {
      testWidgets('a picked file that can’t be read says: $message', (tester) async {
        phone.picker.error = error;
        await show(tester, const RestorePage());
        await tester.tap(find.text('Choose a backup file…'));
        await tester.pumpAndSettle();
        expect(find.text(message), findsOneWidget);
      });
    }

    group('results from the computer:', () {
      const fileName = 'suzu-results-2026-12-05-2130.zip';

      /// The computer has songs 1 to [analysed] with song analysis and 1 to [withChords] with chords.
      Future<void> pickResults(WidgetTester tester, {int analysed = 0, int withChords = 0}) async {
        final bytes = await tester.runAsync(() async {
          final computer = inMemoryDatabase();
          final ids = await seedSongs(computer, [
            for (var id = 1; id <= max(analysed, withChords); id++)
              scannedSong(id, title: id == 1 ? 'First song' : null),
          ]);
          for (final id in ids.take(analysed)) {
            await computer.into(computer.songAnalysis).insert(fullResult(id));
          }
          for (final id in ids.take(withChords)) {
            await computer
                .into(computer.songChordResults)
                .insert(chordsRow(id, ChordModel.detailed));
          }
          final bytes = await resultsFileOf(computer);
          await computer.close();
          return bytes;
        });
        phone.picker.picks.add((name: fileName, bytes: bytes));
        await tester.tap(find.text('Choose a backup file…'));
        await tester.pumpAndSettle();
        expect(find.text('Add results from your computer?'), findsOneWidget);
      }

      Finder row(String label, String value) => find.descendant(
        of: find.ancestor(of: find.text(label), matching: find.byType(BackupCountRow)),
        matching: find.text(value),
      );

      Future<void> add(WidgetTester tester) async {
        await tester.tap(find.text('Add'));
        await tester.pumpAndSettle();
        expect(find.byType(RestoreConfirmSheet), findsNothing);
        expect(find.byType(RestoreDoneSheet), findsNothing);
        expect(find.textContaining('Undo'), findsNothing);
      }

      testWidgets('the question, then only what this phone got is counted', (tester) async {
        await seedSongs(phone.db, [scannedSong(2)]);
        phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
        await show(tester, const RestorePage());
        await pickResults(tester, analysed: 4, withChords: 3);
        expect(find.text('Yesterday, 9:30 PM · $fileName'), findsOneWidget);
        expect(row('Song analysis', '4 songs'), findsOneWidget);
        expect(row('Chords', '3 songs'), findsOneWidget);
        expect(find.byType(BackupCountRow), findsNWidgets(2));
        expect(find.text('Nothing else changes'), findsOneWidget);
        expect(find.textContaining('This replaces'), findsNothing);
        await add(tester);
        expect(
          find.text('Added song analysis to 2 songs and chords to 2 songs'),
          findsOneWidget,
          reason: 'songs 3 and 4 are not on this phone',
        );
        expect(phone.folder.filesByFolder[_folderUri], hasLength(1), reason: 'no copy of before');
        await tester.pumpAndSettle(const Duration(seconds: 10));

        await pickResults(tester, analysed: 4, withChords: 3);
        await add(tester);
        expect(
          find.text('Nothing to add. No song on this phone needs these results.'),
          findsOneWidget,
        );
      });

      testWidgets('Cancel adds nothing', (tester) async {
        await show(tester, const RestorePage());
        await pickResults(tester, analysed: 1);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar), findsNothing);
        expect(await phone.db.select(phone.db.songAnalysis).get(), isEmpty);
      });

      testWidgets('only chords', (tester) async {
        await show(tester, const RestorePage());
        await pickResults(tester, withChords: 2);
        expect(find.byType(BackupCountRow), findsOneWidget);
        await add(tester);
        expect(find.text('Added chords to 1 song'), findsOneWidget);
      });

      testWidgets('only song analysis', (tester) async {
        await show(tester, const RestorePage());
        await pickResults(tester, analysed: 2);
        expect(find.byType(BackupCountRow), findsOneWidget);
        await add(tester);
        expect(find.text('Added song analysis to 1 song'), findsOneWidget);
      });

      testWidgets('a failed write says that nothing was changed', (tester) async {
        phone.sound.isLoudnessRefused = true;
        await show(tester, const RestorePage());
        await pickResults(tester, analysed: 1, withChords: 1);
        await add(tester);
        expect(find.text('Couldn’t restore. Nothing was changed.'), findsOneWidget);
        expect(await phone.db.select(phone.db.songChordResults).get(), isEmpty);
      });
    });

    for (final variant in themeVariants) {
      testWidgets('pages and sheets lay out without overflow in ${variant.name}', (tester) async {
        phone.folder.addFile(_folderUri, 'backup-2026-12-05-0300.zip', backupBytes);
        await show(
          tester,
          const BackupPage(),
          brightness: variant.brightness,
          textScale: variant.textScale,
        );
        expect(tester.takeException(), isNull);
        await tester.scrollUntilVisible(
          find.text('Pick a backup and see what it holds first'),
          300,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Yesterday, 3:00 AM'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Restore'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Restore'));
        await tester.pumpAndSettle();
        expect(find.text('Backup restored'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Done'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        phone.picker.picks.add((name: 'notes.zip', bytes: Uint8List.fromList([0, 1, 2, 3])));
        await show(
          tester,
          const RestorePage(),
          brightness: variant.brightness,
          textScale: variant.textScale,
        );
        await tester.tap(find.text('Choose a backup file…'));
        await tester.pumpAndSettle();
        expect(find.text('This isn’t a backup from this app'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await expectAccessibleTapTargets(tester);
      });
    }
  });
}
