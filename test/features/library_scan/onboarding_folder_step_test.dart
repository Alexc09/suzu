import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/option_rows.dart';
import 'package:music_player/core/theme/app_icons.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/library_scan/music_folder_picker_step.dart';
import 'package:music_player/features/library_scan/not_music_folder_hints.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/providers.dart';

import '../../core/ui_test_kit.dart';
import '../../data/test_kit.dart';
import 'scan_test_kit.dart';

void main() {
  late AppDatabase db;
  late FakeLibraryService library;

  setUpAll(loadAppFonts);
  setUp(() {
    db = inMemoryDatabase();
    library = FakeLibraryService(
      songs: [
        songRecord(1),
        songRecord(2),
        songRecord(3, folder: 'Music/Made-up Band/'),
        songRecord(4, folder: 'Music/Audiobooks/'),
        songRecord(5, folder: 'Music/Audiobooks/'),
      ],
      isPermissionGranted: true,
    );
  });
  tearDown(() => db.close());

  Widget app({
    NotMusicFolderHints hints = const NotMusicFolderHints([]),
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => ProviderScope(
    overrides: [
      databaseProvider.overrideWithValue(db),
      libraryServiceProvider.overrideWithValue(library),
      // The real file is read from the asset bundle, which never finishes under the test clock;
      // not_music_folder_hints_test.dart checks the real file.
      notMusicFolderHintsProvider.overrideWithValue(AsyncData(hints)),
    ],
    child: themedApp(
      MusicFolderPickerStep(
        header: const Text('Pick music folders'),
        continueLabel: 'Continue',
        onSaved: () {},
      ),
      brightness: brightness,
      textScale: textScale,
    ),
  );

  final audiobookHints = NotMusicFolderHints([RegExp('audio ?books?', caseSensitive: false)]);

  for (final variant in themeVariants) {
    testWidgets('audiobook folders start unticked in ${variant.name}', (tester) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        app(hints: audiobookHints, brightness: variant.brightness, textScale: variant.textScale),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('1 folder looked like audiobooks or ringtones, so it starts unticked.'),
        findsOneWidget,
      );
      expect(find.text('Folders · 3'), findsOneWidget);
      expect(
        find.text('1 folder skipped. Its songs stay out of the app, but are not deleted.'),
        findsOneWidget,
      );
      expect(find.textContaining('3 songs'), findsOneWidget);
      final audiobooks = find.ancestor(
        of: find.text('Audiobooks'),
        matching: find.byType(OptionRow),
      );
      await tester.scrollUntilVisible(find.text('Audiobooks'), 200);
      expect(_isTicked(tester, audiobooks), isFalse);
      expect(find.text('2 songs · skipped · looks like audiobooks'), findsOneWidget);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('Try again without music says what came out', (tester) async {
    usePhoneWindow(tester);
    library = FakeLibraryService(isPermissionGranted: true);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('No songs found'), findsNothing);
    await tester.tap(find.text('Try again'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('No songs found'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('with no such folders, the note says none were found', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.text('None of your folders look like audiobooks or ringtones.'), findsOneWidget);
    expect(find.text('All ticked'), findsOneWidget);
    expect(find.textContaining('looks like'), findsNothing);
  });

  testWidgets('Continue is off with nothing ticked and on again after a tick', (tester) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(app(hints: audiobookHints));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Songs directly in Music'));
    await tester.scrollUntilVisible(find.text('Made-up Band'), 200);
    await tester.tap(find.text('Made-up Band'));
    await tester.pumpAndSettle();
    expect(find.text('Tick at least one folder.'), findsOneWidget);
    final button = find.ancestor(of: find.text('Continue'), matching: find.byType(FilledButton));
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.tap(find.text('Made-up Band'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);
  });
}

bool _isTicked(WidgetTester tester, Finder row) =>
    tester.any(find.descendant(of: row, matching: find.byIcon(AppIcons.checkBox)));
