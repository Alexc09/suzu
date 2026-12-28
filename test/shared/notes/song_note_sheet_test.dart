import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/shared/notes/song_note_sheet.dart';

import '../../core/ui_test_kit.dart';
import 'notes_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  final box = find.byType(EditableText);

  testWidgets('a new note is saved on one line, without Undo', (tester) async {
    usePhoneWindow(tester);
    final kit = NoteKit(tester);
    await kit.open();
    expect(find.text('Add a note'), findsOne);
    expect(find.text('Paper Lanterns · The Example Band'), findsOne);
    expect(find.text('Only you see it. It shows quietly when this song plays again.'), findsOne);
    expect(find.text('0 / 140'), findsOne);
    expect(find.text('Delete'), findsNothing);

    await tester.enterText(box, '  By the sea,\nlast night. ');
    await tester.pump();
    expect(find.text('26 / 140'), findsOne);
    await kit.tap('Save');

    expect(find.byType(SongNoteSheet), findsNothing);
    expect((await kit.saved())!.words, 'By the sea, last night.');
    expect(find.text('Note saved'), findsOne);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('Enter saves too; an empty note is refused until something is typed', (tester) async {
    usePhoneWindow(tester);
    final kit = NoteKit(tester);
    await kit.open();
    await tester.enterText(box, '   ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Type a few words first.'), findsOne);
    expect(tester.state<EditableTextState>(box).widget.focusNode.hasFocus, isTrue);

    await tester.enterText(box, 'Rain');
    await tester.pump();
    expect(find.text('Type a few words first.'), findsNothing);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await kit.settle();
    expect((await kit.saved())!.words, 'Rain');
  });

  testWidgets('no more than 140 characters go in, an emoji counts as one', (tester) async {
    usePhoneWindow(tester);
    final kit = NoteKit(tester);
    await kit.open();
    await tester.enterText(box, '👩‍👩‍👧' * (maxNoteLength + 5));
    await tester.pump();
    expect(find.text('140 / 140'), findsOne);
    await kit.tap('Save');
    expect((await kit.saved())!.words, '👩‍👩‍👧' * maxNoteLength);
  });

  testWidgets('a change keeps the date, and Undo brings the old words back', (tester) async {
    usePhoneWindow(tester);
    final kit = NoteKit(tester);
    await kit.open(note: 'By the sea.');
    expect(find.text('Change note'), findsOne);
    expect(find.text('Written November 28, 2026. Changing the words keeps this date.'), findsOne);
    await tester.enterText(box, 'In the hills.');
    await kit.tap('Save');
    final changed = (await kit.saved())!;
    expect((changed.words, changed.writtenAt), ('In the hills.', noteWritten));
    expect(find.text('Note changed'), findsOne);
    await kit.tap('Undo');
    expect((await kit.saved())!.words, 'By the sea.');
  });

  testWidgets('Save without a change closes the sheet and says nothing', (tester) async {
    usePhoneWindow(tester);
    final kit = NoteKit(tester);
    await kit.open(note: 'By the sea.');
    await kit.tap('Save');
    expect(find.byType(SongNoteSheet), findsNothing);
    expect(find.text('Note changed'), findsNothing);
  });

  testWidgets('Delete, and Undo brings the note back with its date', (tester) async {
    usePhoneWindow(tester);
    final kit = NoteKit(tester);
    await kit.open(note: 'By the sea.');
    final before = await kit.saved();
    await kit.tap('Delete');
    expect(await kit.saved(), isNull);
    expect(find.text('Note deleted'), findsOne);
    await kit.tap('Undo');
    expect(await kit.saved(), before);
  });

  testWidgets('a failed save is told', (tester) async {
    usePhoneWindow(tester);
    final kit = NoteKit(tester);
    await kit.open();
    await tester.enterText(box, 'By the sea.');
    // Its song is gone from the library.
    await tester.runAsync(() => kit.db.delete(kit.db.songs).go());
    await kit.tap('Save');
    expect(find.text('Couldn’t save. Nothing was changed.'), findsOne);
    expect(find.text('Note saved'), findsNothing);
  });

  for (final close in ['Cancel', 'Back', 'a tap outside']) {
    testWidgets('$close closes the sheet and drops the words, as New playlist does', (
      tester,
    ) async {
      usePhoneWindow(tester);
      final kit = NoteKit(tester);
      await kit.open();
      await tester.enterText(box, 'By the sea.');
      switch (close) {
        case 'Cancel':
          await tester.tap(find.text('Cancel'));
        case 'Back':
          await tester.binding.handlePopRoute();
        default:
          await tester.tapAt(const Offset(200, 60));
      }
      await kit.settle();
      expect(find.byType(SongNoteSheet), findsNothing);
      expect(await kit.saved(), isNull);
    });
  }

  testWidgets('a screen reader hears the box, what is left, and the refusal', (tester) async {
    usePhoneWindow(tester);
    final handle = tester.ensureSemantics();
    final kit = NoteKit(tester);
    await kit.open(note: 'By the sea.');
    expect(find.bySemanticsLabel(RegExp('Your note')), findsOne);
    expect(find.bySemanticsLabel('129 characters remaining'), findsOne);
    await tester.enterText(box, '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final refusal = tester.getSemantics(find.text('Type a few words first.'));
    expect(refusal.flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
    await expectAccessibleTapTargets(tester);
  });

  // Galaxy S23, in dp, with about the height of its keyboard.
  const upright = (name: 'upright', size: Size(411, 891), keyboard: 330.0);
  const sideways = (name: 'sideways', size: Size(891, 411), keyboard: 230.0);
  for (final screen in [upright, sideways]) {
    for (final theme in themeVariants) {
      testWidgets('${screen.name}, ${theme.name}: box and buttons over the keyboard', (
        tester,
      ) async {
        usePhoneWindow(tester, size: screen.size);
        tester.view.viewInsets = FakeViewPadding(bottom: screen.keyboard * 2);
        await NoteKit(tester).open(
          note: 'A long walk home. ' * 7,
          brightness: theme.brightness,
          textScale: theme.textScale,
        );
        expect(tester.takeException(), isNull);
        final free = Offset.zero & Size(screen.size.width, screen.size.height - screen.keyboard);
        for (final button in ['Delete', 'Cancel', 'Save']) {
          final rect = tester.getRect(find.text(button));
          expect(free.contains(rect.topLeft) && free.contains(rect.bottomRight), isTrue);
          expect(find.text(button).hitTestable(), findsOne);
        }
        final editor = tester.state<EditableTextState>(box).renderEditable;
        final cursor = editor.localToGlobal(
          editor
              .getLocalRectForCaret(
                tester.state<EditableTextState>(box).textEditingValue.selection.extent,
              )
              .center,
        );
        expect(free.contains(cursor), isTrue, reason: 'the cursor is at $cursor');
        expect(cursor.dy, lessThan(tester.getRect(find.text('Delete')).top));
      });
    }
  }
}
