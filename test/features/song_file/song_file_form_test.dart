import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/glass/glass_switch.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/features/song_file/song_file_form.dart';
import 'package:music_player/features/song_file/song_file_state.dart';
import 'package:music_player/features/song_file/song_file_view_model.dart';
import 'package:music_player/platform/song_file_service.dart';

import '../../core/ui_test_kit.dart';
import 'song_file_kit.dart';

Widget form(SongFileSource source) => Consumer(
  builder: (context, ref, _) => SongFileFormView(
    state: ref.watch(songFileViewModelProvider(source)),
    model: ref.read(songFileViewModelProvider(source).notifier),
    subtitle: 'Paper Lanterns · The Kites',
    heard: heardNow,
    isInLibrary: isInMusic,
    onCancel: () => Navigator.of(context).pop(),
  ),
);

void main() {
  setUpAll(loadAppFonts);

  VoidCallback? saveOf(WidgetTester tester) =>
      tester.widget<PillButton>(find.widgetWithText(PillButton, 'Save')).onPressed;

  for (final variant in themeVariants) {
    testWidgets('the form, ${variant.name}', (tester) async {
      final stage = SheetStage(tester);
      await stage.show(
        (_) => form(paperLanterns()),
        brightness: variant.brightness,
        textScale: variant.textScale,
      );
      expect(stage.typed, 'Paper Lanterns (Edited)');
      for (final text in [
        'Save as a song file',
        'Paper Lanterns · The Kites',
        '.mp3',
        heardNow,
        'Add your equalizer too',
        'Music/Suzu',
        'Shows in your library with your other songs',
        'About 14 MB',
        'MP3, 320 kbps · 21.4 GB free',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('the cursor is at the end and nothing is selected', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns()));
    final box = tester.widget<TextField>(find.byType(TextField));
    expect(box.controller!.selection, TextSelection.collapsed(offset: stage.typed.length));
    expect(tester.testTextInput.isVisible, isTrue);
  });

  testWidgets('the box grows to three lines, and line breaks become spaces', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns()));
    double height() => tester.getSize(find.byType(TextField)).height;
    await stage.type('One');
    final oneLine = height();
    expect(oneLine, 56);
    await stage.type('Paper\nLanterns');
    expect(stage.typed, 'Paper Lanterns');
    await stage.type('Paper Lanterns ' * 5);
    final threeLines = height();
    expect(threeLines, 56 + 2 * 20);
    await stage.type('Paper Lanterns ' * 9);
    expect(height(), threeLines);
  });

  testWidgets('a line break in the middle leaves the cursor where it is', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns()));
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'Paper\nLanterns',
        selection: TextSelection.collapsed(offset: 6),
      ),
    );
    await tester.pumpAndSettle();
    expect(stage.typed, 'Paper Lanterns');
    final box = tester.widget<TextField>(find.byType(TextField));
    expect(box.controller!.selection.baseOffset, 6);
  });

  testWidgets('Enter saves, once', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns()));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(stage.files.starts.single.nameWithoutExtension, 'Paper Lanterns (Edited)');
  });

  testWidgets('two quick taps on Save save once', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns()));
    await tester.tap(find.text('Save'));
    await tester.tap(find.text('Save'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(stage.files.starts, hasLength(1));
  });

  testWidgets('a name with a problem is not saved, and the message is read out', (tester) async {
    final stage = SheetStage(tester);
    final semantics = tester.ensureSemantics();
    await stage.show((_) => form(paperLanterns()));
    for (final (name, message) in [
      ('AC/DC: live', 'Take out “/” and “:”. File names can’t have / \\ : * ? " < > |'),
      ('.hidden', 'File names can’t start with a dot.'),
      ('a' * 121, 'File names can be up to 120 characters.'),
      ('灯' * 90, 'This name is too long for a file. Make it shorter.'),
    ]) {
      await stage.type(name);
      expect(
        tester.getSemantics(find.text(message)),
        isSemantics(isLiveRegion: true, label: message),
      );
      await stage.tap('Save');
    }
    await stage.type('');
    expect(find.text('Type a file name.'), findsNothing);
    await stage.tap('Save');
    expect(find.text('Type a file name.'), findsOneWidget);
    expect(stage.files.starts, isEmpty);
    semantics.dispose();
  });

  testWidgets('Use “…” takes the free name', (tester) async {
    final stage = SheetStage(
      tester,
      files: {
        null: ['Lanterns.mp3'],
      },
    );
    await stage.show((_) => form(paperLanterns()));
    await stage.type('Lanterns');
    expect(
      find.text('There’s already a file called “Lanterns.mp3” in Music/Suzu.'),
      findsOneWidget,
    );
    await stage.tap('Use “Lanterns 2”');
    expect(stage.typed, 'Lanterns 2');
    expect(find.textContaining('already a file'), findsNothing);
    await stage.tap('Save');
    expect(stage.files.starts.single.nameWithoutExtension, 'Lanterns 2');
  });

  testWidgets('another folder: the filled-in name follows it', (tester) async {
    final stage = SheetStage(
      tester,
      files: {
        live.treeUri: ['Paper Lanterns (Edited).mp3'],
      },
    );
    await stage.show((_) => form(paperLanterns()));
    stage.system.folderToPick = live;
    await stage.tap('Music/Suzu');
    expect(find.text('Music/Live'), findsOneWidget);
    expect(stage.typed, 'Paper Lanterns (Edited 2)');

    stage.system.folderToPick = documents;
    await stage.tap('Music/Live');
    expect(
      find.text('Suzu doesn’t look in this folder, so the file won’t show in your library'),
      findsOneWidget,
    );
  });

  testWidgets('the folder row says what it does', (tester) async {
    final semantics = tester.ensureSemantics();
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns()));
    expect(
      tester.getSemantics(find.text('Music/Suzu')),
      isSemantics(
        isButton: true,
        hasTapAction: true,
        label:
            'Folder: Music/Suzu. Choose another folder\nShows in your library with your other songs',
      ),
    );
    semantics.dispose();
  });

  testWidgets('the equalizer goes in only when the switch is on', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns()));
    expect(tester.widget<GlassSwitch>(find.byType(GlassSwitch)).value, isFalse);
    await stage.tap('Add your equalizer too');
    await stage.tap('Save');
    expect(stage.files.starts.single.withEqualizer, isTrue);
  });

  testWidgets('with the equalizer off the switch can’t be used', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns(isEqualizerOn: false)));
    expect(find.text('Your equalizer is off, so there is nothing to add.'), findsOneWidget);
    expect(tester.widget<GlassSwitch>(find.byType(GlassSwitch)).onChanged, isNull);
  });

  testWidgets('Save waits while another song is being saved', (tester) async {
    const message = 'Another song is being saved. You can save this one when it’s done.';
    final stage = SheetStage(tester);
    stage.files.running = const SongFileStatus(
      songId: 2,
      fileName: 'Glass Harbour (Edited).mp3',
      percent: 10,
      isRunning: true,
    );
    await stage.show((_) => form(paperLanterns()));
    expect(find.text(message), findsOneWidget);
    expect(saveOf(tester), isNull);
    stage.files.finish();
    await tester.pumpAndSettle();
    expect(find.text(message), findsNothing);
    expect(saveOf(tester), isNotNull);
  });

  testWidgets('a song that can’t be saved: Save is off and Enter does nothing', (tester) async {
    const notSupported = SongFileProblem.notSupported;
    for (final (extension, problem, message) in [
      ('wma', notSupported, 'WMA songs can’t be saved as a new file.'),
      ('ogg', notSupported, 'This song can’t be saved as a new file.'),
      ('opus', notSupported, 'This song can’t be saved as a new file.'),
      ('m4a', notSupported, 'This song can’t be saved as a new file.'),
      ('flac', notSupported, 'This song can’t be saved as a new file.'),
      ('m4a', SongFileProblem.tooLarge, 'This song is too long to save as an M4A.'),
    ]) {
      final stage = SheetStage(
        tester,
        plan: planOf(extension: extension, problem: problem),
      );
      await tester.pumpWidget(const SizedBox());
      await stage.show((_) => form(paperLanterns()));
      expect(find.text(message), findsOneWidget);
      expect(saveOf(tester), isNull);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
      expect(stage.files.starts, isEmpty);
    }
  });

  testWidgets('the keyboard is closed before the folder picker opens', (tester) async {
    final stage = SheetStage(tester);
    await stage.show((_) => form(paperLanterns()));
    expect(tester.testTextInput.isVisible, isTrue);
    await stage.tap('Music/Suzu');
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('Android 9: Save is off until a folder is chosen', (tester) async {
    final stage = SheetStage(tester);
    stage.files.plans[null] = planOf(problem: SongFileProblem.folderUnavailable);
    await stage.show((_) => form(paperLanterns()));
    expect(find.text('Choose a folder'), findsOneWidget);
    expect(find.text('On this phone, choose a folder before saving.'), findsOneWidget);
    expect(saveOf(tester), isNull);
    stage.system.folderToPick = live;
    await stage.tap('Choose a folder');
    await stage.tap('Save');
    expect(stage.files.starts.single.treeUri, live.treeUri);
  });

  testWidgets('a lossless file, and a storage that does not say its room', (tester) async {
    final stage = SheetStage(
      tester,
      plan: planOf(extension: 'flac', kbps: null, expectedBytes: 3120000, freeBytes: null),
    );
    await stage.show((_) => form(paperLanterns()));
    expect(find.text('About 3.1 MB'), findsOneWidget);
    expect(find.text('FLAC, lossless, 16-bit'), findsOneWidget);
  });

  for (final (name, size, keyboard, textScale) in [
    ('200% text at 320', narrowPhone, 0.0, largeTextScale),
    ('200% text at 320 with the keyboard', narrowPhone, keyboardHeight, largeTextScale),
    ('sideways with the keyboard', const Size(800, 360), 200.0, 1.0),
    ('sideways at 200% text', const Size(800, 360), 0.0, largeTextScale),
  ]) {
    testWidgets('everything can be reached: $name', (tester) async {
      final stage = SheetStage(
        tester,
        files: {
          null: ['Lanterns.mp3'],
        },
      );
      await stage.show(
        (_) => form(paperLanterns()),
        size: size,
        keyboard: keyboard,
        textScale: textScale,
      );
      await stage.type('Lanterns');
      expect(tester.takeException(), isNull);
      for (final text in [
        'Lanterns',
        'Use “Lanterns 2”',
        heardNow,
        'Add your equalizer too',
        'Music/Suzu',
        'About 14 MB',
        'Cancel',
        'Save',
      ]) {
        await expectReachable(tester, text, keyboard: keyboard);
      }
    });
  }
}
