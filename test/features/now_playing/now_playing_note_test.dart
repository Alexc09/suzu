import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/ai_tag_chip.dart';
import 'package:music_player/data/database/app_database.dart' show SongNote;
import 'package:music_player/data/song_note_providers.dart';
import 'package:music_player/features/now_playing/now_playing_controls.dart';
import 'package:music_player/features/now_playing/now_playing_tag_row.dart';
import 'package:music_player/features/now_playing/now_playing_title.dart';
import 'package:music_player/shared/notes/note_date.dart';
import 'package:music_player/shared/notes/song_note_sheet.dart';

import '../../core/ui_test_kit.dart';
import 'chords_test_kit.dart';
import 'now_playing_test_kit.dart';

const String _short = 'By the sea.';
final String _longest = 'A long walk home ' * 8 + 'Rain';

/// The user's own note beside the style chip on Now playing.
void main() {
  setUpAll(loadAppFonts);

  Future<ChordsKit> open(
    WidgetTester tester, {
    bool hasTags = true,
    bool isAiOn = true,
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    final kit = ChordsKit(tester);
    await kit.open(
      opensChords: false,
      keyTag: hasTags ? 'C major' : null,
      isAiOn: isAiOn,
      brightness: brightness,
      textScale: textScale,
    );
    return kit;
  }

  SongNotesRepository notesOf(ChordsKit kit) => kit.container.read(songNotesRepositoryProvider);

  Future<void> save(ChordsKit kit, int song, String words) async {
    await kit.tester.runAsync(() => notesOf(kit).save(kit.ids[song], words));
    await kit.settle();
  }

  Future<SongNote?> saved(ChordsKit kit, int song) async => (await kit.tester.runAsync(
    () async => (note: await notesOf(kit).watchNote(kit.ids[song]).first),
  ))!.note;

  List<Rect> places(WidgetTester tester) => [
    for (final part in [NowPlayingTitle, NowPlayingSeekBar, NowPlayingControls])
      tester.getRect(find.byType(part)),
  ];

  final row = find.byType(NowPlayingTagRow);

  const screens = [
    (name: 'upright', size: phoneSize),
    (name: 'sideways', size: Size(891, 411)),
    (name: 'low sideways', size: Size(740, 330)),
  ];
  for (final screen in screens) {
    for (final theme in themeVariants) {
      testWidgets('${screen.name}, ${theme.name}: beside the chip nothing moves', (tester) async {
        usePhoneWindow(tester, size: screen.size);
        final kit = await open(tester, brightness: theme.brightness, textScale: theme.textScale);
        final chip = tester.getRect(find.byType(AiTagChip));
        final without = places(tester);
        final height = tester.getSize(row).height;

        for (final words in [_short, _longest]) {
          await save(kit, 0, words);
          expect(tester.takeException(), isNull);
          expect(places(tester), without, reason: words);
          expect(tester.getRect(find.byType(AiTagChip)), chip, reason: words);
          expect(tester.getSize(row).height, height);
          final note = tester.getRect(find.byType(NowPlayingNote));
          expect(note.left, chip.right + 8);
          expect(note.width, greaterThanOrEqualTo(48));
          expect(note.height, greaterThanOrEqualTo(48));
          // The low screen's line scrolls sideways instead.
          if (screen.name != 'low sideways') {
            expect(note.right, lessThanOrEqualTo(screen.size.width - 24));
          }
        }
        final paragraph = tester.renderObject<RenderBox>(find.text(_longest));
        expect(
          paragraph.size.width,
          lessThan(paragraph.getMaxIntrinsicWidth(double.infinity)),
          reason: 'cut',
        );

        await tester.runAsync(() => notesOf(kit).delete(kit.ids[0]));
        await kit.settle();
        expect(find.byType(NowPlayingNote), findsNothing);
        expect(places(tester), without);
        await kit.close();
      });
    }
  }

  for (final (name, hasTags, isAiOn) in [
    ('AI features off', true, false),
    ('a song without tags', false, true),
  ]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('$name, text ×$textScale: the note takes the row as the chip does', (
        tester,
      ) async {
        usePhoneWindow(tester);
        var kit = await open(tester, textScale: textScale);
        final withChip = places(tester);
        final height = tester.getSize(row).height;
        await kit.close();

        kit = await open(tester, hasTags: hasTags, isAiOn: isAiOn, textScale: textScale);
        expect(find.byType(AiTagChip), findsNothing);
        expect(row, findsNothing, reason: 'no room is kept');
        await save(kit, 0, _longest);
        expect(tester.takeException(), isNull);
        expect(find.byType(AiTagChip), findsNothing);
        expect(find.text(_longest).hitTestable(), findsOne);
        expect(tester.getSize(row).height, height);
        expect(places(tester).first.left, withChip.first.left);
        // The same gap from the title to the row and from the row to the seek bar.
        final now = places(tester);
        expect(now[1].top - now[0].bottom, withChip[1].top - withChip[0].bottom);
        await kit.close();
      });
    }
  }

  testWidgets('the next song never shows the last note, and its place stays while its own loads', (
    tester,
  ) async {
    usePhoneWindow(tester);
    // A stream per song, so the test says when a note is read.
    final streams = <int, StreamController<SongNote?>>{};
    StreamController<SongNote?> noteOf(int songId) =>
        streams.putIfAbsent(songId, StreamController<SongNote?>.broadcast);
    final kit = ChordsKit(tester);
    await kit.open(
      opensChords: false,
      overrides: [songNoteProvider.overrideWith((ref, songId) => noteOf(songId).stream)],
    );
    SongNote note(int song, String words) =>
        SongNote(songId: kit.ids[song], words: words, writtenAt: DateTime(2026, 11, 28));
    expect(row, findsNothing);
    noteOf(kit.ids[0]).add(note(0, _short));
    await kit.settle();
    expect(find.text(_short).hitTestable(), findsOne);
    final before = places(tester);

    await kit.player.skipToIndex(1);
    for (var frame = 0; frame < 20; frame++) {
      await kit.settle(rounds: 1);
      expect(find.text(_short), findsNothing);
      expect(places(tester).skip(1), before.skip(1));
    }
    expect(find.text(madeUpTitles[1]), findsWidgets, reason: 'the new song is on');
    expect(find.bySemanticsLabel(RegExp('Your note')), findsNothing);

    noteOf(kit.ids[1]).add(note(1, 'In the hills.'));
    await kit.settle();
    expect(find.text('In the hills.').hitTestable(), findsOne);
    expect(places(tester).skip(1), before.skip(1));
    await kit.close();
    for (final stream in streams.values) {
      await stream.close();
    }
  });

  testWidgets('a next song without a note leaves no room behind', (tester) async {
    usePhoneWindow(tester);
    final kit = await open(tester, hasTags: false);
    await save(kit, 0, _short);
    expect(row, findsOne);
    await kit.player.skipToIndex(1);
    await kit.settle();
    expect(row, findsNothing);
    await kit.close();
  });

  testWidgets('a file from another app has no note', (tester) async {
    usePhoneWindow(tester);
    final kit = await open(tester, hasTags: false);
    await save(kit, 0, _short);
    await kit.player.setQueue([queueItem(-1, title: 'Opened File')]);
    await kit.settle();
    expect(tester.takeException(), isNull);
    expect(row, findsNothing);
    await kit.close();
  });

  testWidgets('a tap opens Change note; Save goes to its song after the song has changed', (
    tester,
  ) async {
    usePhoneWindow(tester);
    final kit = await open(tester);
    await save(kit, 0, _short);
    // In the touch room above the words.
    await tester.tapAt(tester.getRect(find.byType(NowPlayingNote)).topCenter + const Offset(0, 2));
    await kit.settle();
    expect(find.text('Change note'), findsOne);
    expect(find.textContaining(madeUpTitles[0]), findsWidgets);

    await kit.player.skipToIndex(1);
    await kit.settle();
    expect(find.byType(SongNoteSheet), findsOne);
    await tester.enterText(find.byType(EditableText), 'In the hills.');
    await tester.tap(find.text('Save'));
    await kit.settle();
    expect(find.byType(SongNoteSheet), findsNothing);
    expect(find.text('Note changed'), findsOne);
    expect((await saved(kit, 0))?.words, 'In the hills.');
    expect(await saved(kit, 1), isNull);
    expect(find.byType(NowPlayingNote), findsNothing);
    await kit.close();
  });

  testWidgets('a screen reader hears the words, the day and what a tap does', (tester) async {
    usePhoneWindow(tester);
    final handle = tester.ensureSemantics();
    final kit = await open(tester);
    await save(kit, 0, 'By the sea');
    final day = noteDate(tester.element(row), (await saved(kit, 0))!.writtenAt);
    final note = find.bySemanticsLabel('Your note: By the sea. Written $day. Change it');
    expect(note, findsOne);
    final node = tester.getSemantics(note);
    expect(node, isSemantics(isButton: true, hasTapAction: true));
    expect(node.rect.height, greaterThanOrEqualTo(48));
    handle.dispose();
    await kit.close();
  });

  group('the row alone, a long chip at 200% text', () {
    Future<Size> pumpRow(WidgetTester tester, {required List<String> styles, String? note}) async {
      usePhoneWindow(tester);
      await tester.pumpWidget(
        themedApp(
          Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 364,
              child: Align(
                alignment: Alignment.topLeft,
                child: NowPlayingTagRow(
                  chip: AiTagChip(confidence: AiTagConfidence.sure, styleNames: styles),
                  note: note == null
                      ? null
                      : NowPlayingNote(
                          note: SongNote(songId: 1, words: note, writtenAt: DateTime(2026, 11, 28)),
                          onTap: () {},
                        ),
                ),
              ),
            ),
          ),
          textScale: 2,
        ),
      );
      expect(tester.takeException(), isNull);
      return tester.getSize(row);
    }

    testWidgets('on two lines it makes room for the note without a third', (tester) async {
      const styles = ['Ambient', 'Dream pop', 'Folk'];
      final without = await pumpRow(tester, styles: styles);
      final both = await pumpRow(tester, styles: styles, note: _longest);
      expect(both.height, without.height);
      expect(both.width, lessThanOrEqualTo(364));
      expect(find.byType(NowPlayingNote).hitTestable(), findsOne);
      expect(tester.getSize(find.byType(NowPlayingNote)).width, greaterThanOrEqualTo(48));
    });

    testWidgets('that fills the line stays whole, and the note is not drawn or read', (
      tester,
    ) async {
      const styles = ['Contemporary folk pop'];
      final handle = tester.ensureSemantics();
      final without = await pumpRow(tester, styles: styles);
      expect(await pumpRow(tester, styles: styles, note: _longest), without);
      expect(find.byType(NowPlayingNote).hitTestable(), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Your note')), findsNothing);
      handle.dispose();
    });
  });
}
