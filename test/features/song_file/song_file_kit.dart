import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/bottom_sheet_frame.dart';
import 'package:music_player/features/song_file/song_file_state.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_file_service.dart';
import 'package:music_player/platform/fake_system_service.dart';
import 'package:music_player/platform/models.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_file_service.dart';

import '../../core/ui_test_kit.dart';

// Made-up songs and folders for the tests of the sheet "Save as a song file".

const String heardNow = 'Slowed + reverb · speed 0.85× · pitch −2.8 st';

/// As with Music as the only place to look for music.
bool isInMusic(ExportFolder? folder) => folder == null || folder == live;

const Size smallPhone = Size(360, 800);
const Size narrowPhone = Size(320, 640);
const double keyboardHeight = 280;

const ExportFolder live = ExportFolder(
  treeUri: 'tree:live',
  storageRoot: 'primary',
  relativePath: 'Music/Live',
  label: 'Live',
);
const ExportFolder documents = ExportFolder(
  treeUri: 'tree:documents',
  storageRoot: 'primary',
  relativePath: 'Documents',
  label: 'Documents',
);

SongFilePlan planOf({
  String extension = 'mp3',
  int? kbps = 320,
  int expectedBytes = 14000000,
  int neededBytes = 28000000,
  int? freeBytes = 21400000000,
  SongFileProblem? problem,
}) => SongFilePlan(
  extension: extension,
  kbps: kbps,
  expectedBytes: expectedBytes,
  neededBytes: neededBytes,
  freeBytes: freeBytes,
  problem: problem,
);

SongFileSource paperLanterns({bool isEqualizerOn = true}) => SongFileSource(
  mediaStoreId: 101,
  songId: 1,
  title: 'Paper Lanterns',
  editedWord: 'Edited',
  isEqualizerOn: isEqualizerOn,
);

/// A phone with a page and a sheet over it.
class SheetStage {
  SheetStage(this.tester, {SongFilePlan? plan, Map<String?, List<String>>? files})
    : files = FakeSongFileService(planNow: plan ?? planOf(), files: files);

  final WidgetTester tester;
  final FakeSongFileService files;
  final FakeSystemService system = FakeSystemService();
  final FakeLibraryService library = FakeLibraryService();

  /// Shows the page; "open" on it opens the sheet.
  Future<void> show(
    WidgetBuilder sheet, {
    Size size = smallPhone,
    double keyboard = 0,
    Brightness brightness = Brightness.light,
    double textScale = 1,
    List<Override> overrides = const [],
  }) async {
    usePhoneWindow(tester, size: size);
    setKeyboard(keyboard);
    addTearDown(files.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          songFileServiceProvider.overrideWithValue(files),
          systemServiceProvider.overrideWithValue(system),
          libraryServiceProvider.overrideWithValue(library),
          ...overrides,
        ],
        child: themedApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showAppBottomSheet<void>(context: context, builder: sheet),
              child: const Text('open'),
            ),
          ),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await open();
  }

  Future<void> open() => tap('open');

  void setKeyboard(double height) =>
      tester.view.viewInsets = FakeViewPadding(bottom: height * tester.view.devicePixelRatio);

  Future<void> tap(String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> type(String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pumpAndSettle();
  }

  String get typed => tester.widget<TextField>(find.byType(TextField)).controller!.text;
}

/// Scrolls to [text] and checks that it is on the screen, above the keyboard.
Future<void> expectReachable(WidgetTester tester, String text, {double keyboard = 0}) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
  final rect = tester.getRect(finder);
  expect(rect.top, greaterThanOrEqualTo(0), reason: text);
  expect(rect.bottom, lessThanOrEqualTo(screen.height - keyboard), reason: text);
  expect(finder.hitTestable(), findsOneWidget, reason: text);
}
