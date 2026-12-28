import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/features/now_playing/now_playing_page.dart';
import 'package:music_player/features/now_playing/song_info_note.dart';
import 'package:music_player/features/now_playing/song_info_sheet.dart';
import 'package:music_player/shared/notes/song_note_sheet.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<ChordsKit> openInfo(
    WidgetTester tester, {
    String? note,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    final kit = ChordsKit(tester);
    await kit.open(opensChords: false, brightness: brightness, textScale: textScale);
    if (note != null) {
      final notes = kit.container.read(songNotesRepositoryProvider);
      await tester.runAsync(() => notes.save(kit.ids[0], note));
    }
    showSongInfoSheet(tester.element(find.byType(NowPlayingPage)), kit.ids[0]);
    await kit.settle();
    await tester.ensureVisible(find.byType(SongInfoNote));
    await kit.settle(rounds: 2);
    return kit;
  }

  testWidgets('add, change and delete, each back on Song info; Undo brings the note back', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = await openInfo(tester);
    await tester.tap(find.text('Add a note'));
    await kit.settle();
    await tester.enterText(find.byType(EditableText), 'By the sea.');
    await tester.tap(find.text('Save'));
    await kit.settle();
    expect(find.byType(SongNoteSheet), findsNothing);
    expect(find.byType(SongInfoSheet), findsOne);
    expect(find.text('“By the sea.”'), findsOne);
    expect(find.text('Note saved'), findsOne);
    expect(find.textContaining('Your note · '), findsOne);

    await tester.tap(find.text('Change'));
    await kit.settle();
    expect(find.text('Change note'), findsOne);
    await tester.enterText(find.byType(EditableText), 'In the hills.');
    await tester.tap(find.text('Save'));
    await kit.settle();
    expect(find.text('“In the hills.”'), findsOne);
    await tester.tap(find.text('Undo'));
    await kit.settle();
    expect(find.text('“By the sea.”'), findsOne);

    await tester.tap(find.text('Delete'));
    await kit.settle();
    expect(find.text('Add a note'), findsOne);
    expect(find.text('Note deleted'), findsOne);
    await tester.tap(find.text('Undo'));
    await kit.settle();
    expect(find.text('“By the sea.”'), findsOne);
    await kit.close();
  });

  testWidgets('Undo still works on the page after Song info has closed', (tester) async {
    usePhoneWindow(tester);
    final kit = await openInfo(tester, note: 'By the sea.');
    await tester.tap(find.text('Delete'));
    await kit.settle();
    await tester.binding.handlePopRoute();
    await kit.settle();
    expect(find.byType(SongInfoSheet), findsNothing);
    await tester.tap(find.text('Undo'));
    await kit.settle();
    final notes = kit.container.read(songNotesRepositoryProvider);
    final saved = await tester.runAsync(
      () async => (note: await notes.watchNote(kit.ids[0]).first),
    );
    expect(saved!.note?.words, 'By the sea.');
    await kit.close();
  });

  const screens = [(name: 'upright', size: phoneSize), (name: 'sideways', size: Size(891, 411))];
  for (final screen in screens) {
    for (final theme in themeVariants) {
      testWidgets('${screen.name}, ${theme.name}: the longest note shows whole', (tester) async {
        usePhoneWindow(tester, size: screen.size);
        final longest = 'A long walk home ' * 8 + 'Rain';
        expect(longest.length, maxNoteLength);
        final kit = await openInfo(
          tester,
          note: longest,
          brightness: theme.brightness,
          textScale: theme.textScale,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('“$longest”'), findsOne);
        final handle = tester.ensureSemantics();
        await tester.pump();
        for (final label in ['Change note', 'Delete note']) {
          final link = find.bySemanticsLabel(label);
          expect(link, findsOne);
          final area = tester.getSemantics(link).rect.size;
          expect(area.width, greaterThanOrEqualTo(48), reason: label);
          expect(area.height, greaterThanOrEqualTo(48), reason: label);
        }
        handle.dispose();
        await kit.close();
      });
    }
  }
}
