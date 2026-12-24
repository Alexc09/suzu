import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/app/wiring/app_navigation.dart';
import 'package:music_player/app/wiring/interrupted_save_messages.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_motion.dart';
import 'package:music_player/core/theme/app_theme_choice.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/platform/fake_song_file_service.dart';
import 'package:music_player/platform/fake_song_zip_service.dart';
import 'package:music_player/platform/providers.dart';

void main() {
  Future<void> startApp(
    WidgetTester tester, {
    required FakeSongZipService zips,
    required FakeSongFileService files,
  }) async {
    final container = ProviderContainer(
      overrides: [
        songZipServiceProvider.overrideWithValue(zips),
        songFileServiceProvider.overrideWithValue(files),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildAppTheme(AppThemeChoice.system, Brightness.light),
          navigatorKey: container.read(rootNavigatorKeyProvider),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: const Scaffold(),
        ),
      ),
    );
    container.read(interruptedSaveMessagesProvider);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('the next start says that the app closed before a zip was saved', (tester) async {
    await startApp(
      tester,
      zips: FakeSongZipService()..interrupted = 'Long drive.zip',
      files: FakeSongFileService(),
    );
    expect(
      find.text('The app closed before “Long drive.zip” was saved. Export it again.'),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('and before a new song file was saved', (tester) async {
    await startApp(
      tester,
      zips: FakeSongZipService(),
      files: FakeSongFileService()..interrupted = 'Blue Static (Edited).mp3',
    );
    expect(
      find.text('The app closed before “Blue Static (Edited).mp3” was saved. Save it again.'),
      findsOneWidget,
    );
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('with both cut off, the second is told when the first is gone', (tester) async {
    final files = FakeSongFileService()..interrupted = 'Blue Static (Edited).mp3';
    await startApp(
      tester,
      zips: FakeSongZipService()..interrupted = 'Long drive.zip',
      files: files,
    );
    final zipMessage = find.textContaining('Long drive.zip');
    final fileMessage = find.textContaining('Blue Static (Edited).mp3');
    expect(zipMessage, findsOneWidget);
    expect(fileMessage, findsNothing);
    expect(files.interrupted, isNotNull, reason: 'the next start still knows it');

    await tester.pump(AppMotion.snackbarVisible);
    await tester.pumpAndSettle();
    expect(zipMessage, findsNothing);
    expect(fileMessage, findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));
  });

  testWidgets('says nothing when nothing was cut off', (tester) async {
    await startApp(tester, zips: FakeSongZipService(), files: FakeSongFileService());
    expect(find.byType(SnackBar), findsNothing);
  });
}
