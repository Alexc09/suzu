import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/features/tag_editor/tag_editor_page.dart';
import 'package:music_player/features/tag_editor/tag_editor_view_model.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_lyrics_service.dart';
import 'package:music_player/platform/tag_editor_service.dart';

import '../../core/ui_test_kit.dart';
import '../../features/tag_editor/tag_editor_test_kit.dart';
import 'tools_layout_kit.dart';

/// "Edit tags" and its sheets hold their words in every language, at normal and at large text.
void main() {
  setUpAll(loadAppFonts);

  /// The editor for made-up songs with these file tags. [prepare] changes the fake phone first.
  Future<(ToolsStage, TagEditorPhone)> openEditor(
    WidgetTester tester,
    List<Map<String, List<String>>> songs, {
    String? listName,
    bool hasBackupFolder = true,
    SongLyricsFiles? lyrics,
    void Function(TagEditorPhone phone)? prepare,
  }) async {
    final phone = TagEditorPhone(hasBackupFolder: hasBackupFolder);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(phone.db.close);
    });
    final ids = (await tester.runAsync(() async {
      final ids = await phone.seed(songs);
      // A name with ".mp3" counts as a song's own words, which may be cut.
      await phone.db.customStatement("UPDATE songs SET file_name = 'track ' || id || '.wav'");
      return ids;
    }))!;
    prepare?.call(phone);
    final stage = ToolsStage(tester);
    await stage.show(
      [
        ...phone.overrides,
        libraryServiceProvider.overrideWithValue(FakeLibraryService()),
        if (lyrics != null)
          lyricsFilesServiceProvider.overrideWithValue(
            FakeSongLyricsService(lyricsByMediaStoreId: {1: lyrics}),
          ),
      ],
      (context) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TagEditorPage(request: TagEditorRequest(ids, listName: listName)),
        ),
      ),
    );
    return (stage, phone);
  }

  Finder field(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(TextField));
  final save = find.widgetWithText(PillButton, 'Save');
  // A made-up picture of 1 × 1 pixel.
  final cover = FilePicture(
    bytes: base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYGD4DwABBAEAX+XDSwAAAABJRU5ErkJggg==',
    ),
    mimeType: 'image/png',
  );

  testWidgets('one song: suggestions, wrong numbers, the question to discard', (tester) async {
    final (stage, _) = await openEditor(tester, [
      {
        'TITLE': ['Tune (Official Video)'],
        'ARTIST': ['Alpha & Beta'],
        'GENRE': ['Pop / Rock'],
        'DATE': ['2016'],
      },
    ]);
    await stage.check('Edit tags, one song');
    await stage.reachAndTap(find.text('Remove'));
    await stage.reachAndTap(find.text('Split into 2 artists'));
    await stage.reachAndTap(find.text('Split'));
    await stage.reach(field('Year'));
    await stage.type(field('Year'), '20');
    await stage.reach(field('Track number'));
    await stage.type(field('Track number'), 'abc');
    await stage.check('Edit tags, one song changed');
    await stage.tap(find.byTooltip('Back'));
    await stage.check('Edit tags, discard');
    stage.expectNoFaults();
  });

  testWidgets('one song: the cover, the lyrics, the question to save, saving', (tester) async {
    final (stage, phone) = await openEditor(
      tester,
      [
        {
          'TITLE': ['One'],
          'LYRICS': ['La la'],
        },
      ],
      lyrics: const SongLyricsFiles(lrcFileText: '[00:01.00]From the file'),
      prepare: (phone) => phone.files.pictures[1] = [cover],
    );
    await stage.check('Edit tags, with a cover');
    phone.files.nextPickedImage = cover;
    await stage.reachAndTap(find.text('Choose an image…'));
    await stage.check('Edit tags, new cover');
    await stage.reachAndTap(find.text('Remove the cover'));
    await stage.reach(field('Lyrics'));
    await stage.type(field('Lyrics'), 'First line\nSecond line');
    await stage.tap(save);
    await stage.check('Edit tags, save one');
    phone.files.writeGate = Completer<void>();
    await stage.tap(save.last);
    await stage.check('Edit tags, saving one');
    phone.files.writeGate!.complete();
    await stage.settle();
    await stage.check('Edit tags, saved one');
    stage.expectNoFaults();
  });

  testWidgets('several songs: different values, one value for all, saving', (tester) async {
    final (stage, phone) = await openEditor(tester, listName: 'First album', [
      for (var i = 1; i <= 7; i++)
        {
          'TITLE': ['Track $i'],
          'ARTIST': ['Alpha & Beta $i'],
          'ALBUM': ['First album'],
          'ALBUMARTIST': [if (i.isEven) 'Alpha'],
          'GENRE': ['Pop / Rock'],
          'TRACKNUMBER': ['$i'],
          if (i == 1) 'LYRICS': ['La la'],
        },
    ], prepare: (phone) => phone.files.pictures[1] = [cover]);
    await stage.check('Edit tags, several songs');
    await stage.reachAndTap(find.text('Show all 7 songs'));
    await stage.reachAndTap(find.text('Split each one').first);
    await stage.reach(field('Album artist'));
    await stage.type(field('Album artist'), 'Alpha');
    await stage.reachAndTap(find.text('Remove the cover'));
    await stage.check('Edit tags, several songs changed');
    await stage.tap(find.byTooltip('Back'));
    await stage.check('Edit tags, discard several');
    await stage.tap(find.text('Keep editing'));
    await stage.tap(save);
    await stage.check('Edit tags, save several');
    phone.files.writeGate = Completer<void>();
    await stage.tap(find.widgetWithText(PillButton, 'Save 7 files'));
    await stage.check('Edit tags, saving several');
    phone.files.writeGate!.complete();
    await stage.settle();
    await stage.check('Edit tags, saved several');
    stage.expectNoFaults();
  });

  testWidgets('some songs can’t be changed: every reason', (tester) async {
    const problems = TagFileProblem.values;
    final (stage, _) = await openEditor(
      tester,
      [
        for (var i = 0; i <= problems.length; i++)
          {
            'TITLE': ['Track'],
            'ALBUM': ['Old'],
          },
      ],
      prepare: (phone) {
        for (final (index, problem) in problems.indexed) {
          phone.files.nextWriteProblems[index + 2] = problem;
        }
      },
    );
    await stage.reach(field('Album'));
    await stage.type(field('Album'), 'New');
    await stage.tap(save);
    await stage.tap(find.widgetWithText(PillButton, 'Save ${problems.length + 1} files'));
    await stage.check('Edit tags, partly failed');
    stage.expectNoFaults();
  });

  testWidgets('no song could be changed', (tester) async {
    final (stage, _) = await openEditor(tester, [
      {
        'ALBUM': ['Old'],
      },
    ], prepare: (phone) => phone.files.nextWriteProblems[1] = TagFileProblem.writeFailed);
    await stage.reach(field('Album'));
    await stage.type(field('Album'), 'New');
    await stage.tap(save);
    await stage.tap(save.last);
    await stage.check('Edit tags, nothing changed');
    stage.expectNoFaults();
  });

  for (final hasFolder in [true, false]) {
    testWidgets('the backup folder: ${hasFolder ? 'can’t be used' : 'none yet'}', (tester) async {
      final (stage, phone) = await openEditor(tester, [
        {
          'TITLE': ['One'],
        },
      ], hasBackupFolder: hasFolder);
      phone.backupFolder.unavailableFolders.add(TagEditorPhone.backupFolderUri);
      if (!hasFolder) await stage.check('Edit tags, no folder');
      await stage.type(field('Title'), 'Two');
      await stage.tap(save);
      if (hasFolder) await stage.tap(save.last);
      await stage.check('Edit tags, folder sheet $hasFolder');
      stage.expectNoFaults();
    });
  }
}
