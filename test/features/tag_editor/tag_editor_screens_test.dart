import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/data/lyrics/lyrics_providers.dart';
import 'package:music_player/data/settings/settings_providers.dart';
import 'package:music_player/features/library/library_groups.dart';
import 'package:music_player/features/library/song_list_page.dart';
import 'package:music_player/features/tag_editor/tag_editor_page.dart';
import 'package:music_player/features/tag_editor/tag_editor_seams.dart';
import 'package:music_player/features/tag_editor/tag_editor_style.dart';
import 'package:music_player/features/tag_editor/tag_editor_view_model.dart';
import 'package:music_player/features/tag_editor/tag_editor_wording.dart';
import 'package:music_player/platform/fake_library_service.dart';
import 'package:music_player/platform/fake_song_lyrics_service.dart';
import 'package:music_player/platform/providers.dart';
import 'package:music_player/platform/song_lyrics_service.dart';
import 'package:music_player/platform/tag_editor_service.dart';
import 'package:music_player/shared/song_menu/song_actions.dart';

import '../../core/double_tap.dart';
import '../../core/ui_test_kit.dart';
import 'tag_editor_test_kit.dart';

void main() {
  late TagEditorPhone phone;

  setUpAll(loadAppFonts);
  setUp(() => phone = TagEditorPhone());
  tearDown(() => phone.db.close());

  /// A list screen with an Open button that pushes the editor for [ids].
  Future<void> openEditor(
    WidgetTester tester,
    List<int> ids, {
    String? listName,
    Brightness brightness = Brightness.light,
    double textScale = 1,
    List<Override> extra = const [],
  }) async {
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...phone.overrides,
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          ...extra,
        ],
        child: themedApp(
          Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        TagEditorPage(request: TagEditorRequest(ids, listName: listName)),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
          brightness: brightness,
          textScale: textScale,
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) =>
      find.ancestor(of: find.text(label), matching: find.byType(TextField));

  for (final variant in themeVariants) {
    testWidgets('one song, ${variant.name}: file values, suggestions and the year check', (
      tester,
    ) async {
      final ids = await phone.seed([
        {
          'TITLE': ['Tune (Official Video)'],
          'ARTIST': ['Alpha & Beta'],
          'DATE': ['2016-05-01'],
        },
      ]);
      await openEditor(tester, ids, brightness: variant.brightness, textScale: variant.textScale);

      expect(find.text('Edit tags'), findsOneWidget);
      expect(find.text('song 1.mp3'), findsOneWidget);
      expect(find.text('A backup is kept'), findsOneWidget);
      expect(
        find.text(
          'Before any file changes, the old tags are copied to Backups. '
          'You can also undo right after saving.',
        ),
        findsOneWidget,
      );
      expect(find.text('Remove “(Official Video)” from the title?'), findsOneWidget);
      expect(
        find.text('Looks like 2 artists. Split them so each one gets their own artist page?'),
        findsOneWidget,
      );

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Tune'), findsOneWidget);
      expect(find.text('Was: “Tune (Official Video)”'), findsOneWidget);
      expect(find.text('Changed'), findsOneWidget);

      await tester.scrollUntilVisible(
        field('Year'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field('Year'), '20');
      await tester.pumpAndSettle();
      expect(find.text('Type a year with 4 digits, like 2016'), findsOneWidget);
      final save = tester.widget<FilledButton>(
        find.ancestor(of: find.text('Save'), matching: find.byType(FilledButton)),
      );
      expect(save.onPressed, isNull);

      await tester.scrollUntilVisible(
        field('Track number'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final trackError = find.text('Type a track number, like 3 or 3/12');
      for (final bad in ['0', '13/12', 'abc']) {
        await tester.enterText(field('Track number'), bad);
        await tester.pumpAndSettle();
        expect(trackError, findsOneWidget, reason: bad);
      }
      // Not while the second number is still to come, only once the field is left.
      await tester.enterText(field('Track number'), '3/');
      await tester.pumpAndSettle();
      expect(trackError, findsNothing);
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(trackError, findsOneWidget);
      expect(tester.takeException(), isNull);
      await expectAccessibleTapTargets(tester);
    });
  }

  testWidgets('split an artist into chips, then join them back', (tester) async {
    final ids = await phone.seed([
      {
        'ARTIST': ['Alpha & Beta'],
      },
    ]);
    await openEditor(tester, ids);
    await tester.tap(find.text('Split into 2 artists'));
    await tester.pumpAndSettle();
    expect(find.text('Artists · 2'), findsOneWidget);
    expect(find.text('Saved as 2 separate artists in the file.'), findsOneWidget);
    expect(find.text('Changed'), findsOneWidget);
    await tester.tap(find.text('Join into one name'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Alpha & Beta'), findsOneWidget);
    expect(find.text('Artists · 2'), findsNothing);
  });

  testWidgets('a double tap on Remove of the title\'s suggestion changes only the title', (
    tester,
  ) async {
    final ids = await phone.seed([
      {
        'TITLE': ['Night Bus (Official Video)'],
        'ARTIST': ['Alpha & Beta'],
      },
    ]);
    await openEditor(tester, ids);
    final remove = find.text('Remove');
    // The artist's button, brought to where the finger is: how far it moves depends on the text.
    final before = tester.getCenter(find.text('Split into 2 artists')).dy;
    await tapAtTime(tester, tester.getCenter(remove), const Duration(seconds: 1));
    await tester.pumpAndSettle();
    final split = tester.getCenter(find.text('Split into 2 artists'));
    expect(split.dy, lessThan(before));
    await tapAtTime(tester, split, const Duration(milliseconds: 1160));
    await tester.pumpAndSettle();
    expect(find.text('Artists · 2'), findsNothing);
    expect(find.text('Changed'), findsOneWidget);
  });

  for (final songCount in [1, 2]) {
    testWidgets('$songCount songs: Join after the split of a typed name shows that name', (
      tester,
    ) async {
      final ids = await phone.seed([
        for (var i = 1; i <= songCount; i++)
          {
            'TITLE': ['Track $i'],
            'ARTIST': ['Unknown singer'],
          },
      ]);
      await openEditor(tester, ids);
      final typed = find.widgetWithText(TextField, 'Mira Vale & Aoi');
      await tester.enterText(find.widgetWithText(TextField, 'Unknown singer'), 'Mira Vale & Aoi');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Split into 2 artists'));
      await tester.pumpAndSettle();
      expect(typed, findsNothing);
      await tester.tap(find.text('Join into one name'));
      await tester.pumpAndSettle();
      expect(typed, findsOneWidget);
      expect(find.text('Changed'), findsOneWidget);
      await tester.tap(find.byTooltip('Undo change to Artist'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Unknown singer'), findsOneWidget);
      expect(find.text('Changed'), findsNothing);
    });
  }

  testWidgets('several songs: mixed values, Save, the snackbar and Undo', (tester) async {
    final ids = await phone.seed([
      for (var i = 1; i <= 5; i++)
        {
          'TITLE': ['Track $i'],
          'ALBUM': ['First album'],
          'ALBUMARTIST': [if (i.isEven) 'Alpha'],
        },
    ]);
    await openEditor(tester, ids, listName: 'First album', textScale: largeTextScale);
    expect(find.text('Edit 5 songs'), findsOneWidget);
    expect(find.text('5 songs'), findsOneWidget);
    expect(find.text('• Track 4'), findsOneWidget);
    expect(find.text('• Track 5'), findsNothing);
    await tester.tap(find.text('Show all 5 songs'));
    await tester.pumpAndSettle();
    expect(find.text('• Track 5'), findsOneWidget);
    expect(
      find.text('Each song keeps its own title. Type only to give all 5 the same one.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      field('Album artist'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Different on each song: (empty), “Alpha”. Type to set one value for all 5.'),
      findsOneWidget,
    );
    await tester.enterText(field('Album artist'), 'Alpha');
    await tester.pumpAndSettle();
    expect(find.text('For all 5 songs'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes to 3 files?'), findsOneWidget);
    expect(find.text('First album · 2 already match'), findsOneWidget);
    expect(find.text('Album artist · 3 songs'), findsOneWidget);
    expect(find.text('“Alpha”'), findsOneWidget);
    expect(
      find.text(
        'To ${backupPathWords('Backups', 'tags-2026-12-06-0930.zip')}. '
        'Your AI tag fixes don’t change.',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Save 3 files'));
    await pumpMessage(tester);
    expect(find.text('Saved 3 files. The old tags are backed up.'), findsOneWidget);
    expect(find.byType(TagEditorPage), findsNothing);
    expect(phone.files.files[1]!['ALBUMARTIST'], ['Alpha']);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Undone. 3 files have their old tags again.'), findsOneWidget);
    expect(phone.files.files[1]!.containsKey('ALBUMARTIST'), isFalse);
  });

  for (final variant in themeVariants) {
    testWidgets('some files can’t be changed, ${variant.name}: the result sheet', (tester) async {
      final ids = await phone.seed([
        {
          'ALBUM': ['Old'],
        },
        {
          'ALBUM': ['Old'],
        },
      ]);
      phone.files.readProblems[2] = TagFileProblem.unsupportedFileType;
      await phone.db.customStatement("UPDATE songs SET file_name = 'two.wav' WHERE id = ${ids[1]}");
      await openEditor(tester, ids, brightness: variant.brightness, textScale: variant.textScale);
      await tester.scrollUntilVisible(
        field('Album'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(field('Album'), 'New');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save 2 files'));
      await tester.pumpAndSettle();

      expect(find.text('Saved 1 of 2 songs'), findsOneWidget);
      expect(find.text('1 couldn’t be changed, so it was left as it was.'), findsOneWidget);
      expect(
        find.text(
          'WAV file. The app can’t write tags into this file type.\nMusic/Test/two.wav',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(find.text('The saved song’s old tags are backed up'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('OK'));
      await pumpMessage(tester);
      expect(find.text('Saved. The old tags are backed up.'), findsOneWidget);
    });
  }

  for (final (tracks, box, note) in [
    (
      ['5/28', '9/28', ''],
      'Each song keeps its own',
      'Now: 5/28, 9/28 (1 without one). To change a track number, edit that song alone.',
    ),
    (
      ['1', '2', '3', '4', '5', '6', '7'],
      'Each song keeps its own',
      'Now: 1, 2, 3, 4, 5 and 2 more. To change a track number, edit that song alone.',
    ),
    (['', ''], 'No track number', 'To change a track number, edit that song alone.'),
  ]) {
    testWidgets('several songs, track numbers $tracks: shown, not typed', (tester) async {
      final ids = await phone.seed([
        for (final track in tracks)
          {
            if (track.isNotEmpty) 'TRACKNUMBER': [track],
          },
      ]);
      await openEditor(tester, ids);
      await tester.scrollUntilVisible(
        find.text(note),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(box), findsOneWidget);
      expect(field('Track number'), findsNothing);
    });
  }

  for (final (songCount, failing, message) in [
    (5, [4, 5], 'Undone on 3 of 5 files. The others keep their new tags.'),
    (5, [5], 'Undone on 4 of 5 files. The other keeps its new tags.'),
    (5, [1, 2, 3, 4, 5], 'Couldn’t undo. The files keep their new tags.'),
    (1, [1], 'Couldn’t undo. The file keeps its new tags.'),
  ]) {
    testWidgets('Undo fails on ${failing.length} of $songCount', (tester) async {
      final ids = await phone.seed([
        for (var i = 1; i <= songCount; i++)
          {
            'ALBUM': ['Old'],
          },
      ]);
      await openEditor(tester, ids);
      await tester.enterText(field('Album'), 'New');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.widgetWithText(FilledButton, songCount == 1 ? 'Save' : 'Save 5 files').last,
      );
      await pumpMessage(tester);
      for (final id in failing) {
        phone.files.nextWriteProblems[id] = TagFileProblem.writeFailed;
      }
      await tester.tap(find.text('Undo'));
      await pumpMessage(tester);
      expect(find.text(message), findsOneWidget);

      // The message has an Undo of its own, for the files that are left.
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect([for (final tags in phone.files.files.values) tags['ALBUM']], everyElement(['Old']));
      expect(find.text('Undo'), findsNothing);
    });
  }

  testWidgets('the backup folder can’t be used: nothing changes', (tester) async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    phone.backupFolder.unavailableFolders.add(TagEditorPhone.backupFolderUri);
    await openEditor(tester, ids);
    await tester.enterText(field('Title'), 'Two');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await tester.pumpAndSettle();
    expect(find.text('Couldn’t back up the old tags'), findsOneWidget);
    expect(
      find.text(
        'Nothing was changed. The backup folder can’t be used. '
        'Choose another folder, then save again.',
      ),
      findsOneWidget,
    );
    expect(phone.files.files[1]!['TITLE'], ['One']);
  });

  // Review R1-B18: the Save pill ended 8 dp from the screen edge.
  /// A made-up 1×1 PNG, so Image.memory can show it.
  final png = FilePicture(
    bytes: Uint8List.fromList(const [
      0x89,
      0x50,
      0x4E,
      0x47,
      0x0D,
      0x0A,
      0x1A,
      0x0A,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x48,
      0x44,
      0x52,
      0x00,
      0x00,
      0x00,
      0x01,
      0x00,
      0x00,
      0x00,
      0x01,
      0x08,
      0x06,
      0x00,
      0x00,
      0x00,
      0x1F,
      0x15,
      0xC4,
      0x89,
      0x00,
      0x00,
      0x00,
      0x0D,
      0x49,
      0x44,
      0x41,
      0x54,
      0x78,
      0x9C,
      0x63,
      0x60,
      0x60,
      0x60,
      0xF8,
      0x0F,
      0x00,
      0x01,
      0x04,
      0x01,
      0x00,
      0x5F,
      0xE5,
      0xC3,
      0x4B,
      0x00,
      0x00,
      0x00,
      0x00,
      0x49,
      0x45,
      0x4E,
      0x44,
      0xAE,
      0x42,
      0x60,
      0x82,
    ]),
    mimeType: 'image/png',
  );

  for (final variant in themeVariants) {
    testWidgets('one song, ${variant.name}: pick a new cover and type lyrics, then save', (
      tester,
    ) async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
        },
      ]);
      final oldCover = FilePicture(bytes: Uint8List.fromList([1, 2, 3]), mimeType: 'image/jpeg');
      phone.files.pictures[1] = [oldCover];
      phone.files.nextPickedImage = png;
      await openEditor(tester, ids, brightness: variant.brightness, textScale: variant.textScale);
      final list = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(find.text('Cover in the file'), 200, scrollable: list);
      expect(find.text('The picture saved inside the song'), findsOneWidget);
      expect(find.text('Remove the cover'), findsOneWidget);
      // To the middle: at the edges the page's bars lie over it.
      await Scrollable.ensureVisible(tester.element(find.text('Choose an image…')), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose an image…'));
      await tester.pumpAndSettle();
      expect(find.text('Picked from your photos'), findsOneWidget);

      await tester.scrollUntilVisible(field('Lyrics'), 200, scrollable: list);
      expect(find.text('Plain text, saved inside the music file.'), findsOneWidget);
      await tester.enterText(field('Lyrics'), 'First line\nSecond line');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('New lyrics, 2 lines'), findsOneWidget);
      expect(find.text('Cover'), findsWidgets);
      expect(find.text('New image'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.widgetWithText(PillButton, 'Save').last);
      await pumpMessage(tester);
      expect(phone.files.files[1]!['LYRICS'], ['First line\nSecond line']);
      expect(phone.files.pictures[1], [png]);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(phone.files.pictures[1], [oldCover]);
      expect(phone.files.files[1]!.containsKey('LYRICS'), isFalse);
    });
  }

  for (final (files, help) in [
    (
      const SongLyricsFiles(lrcFileText: '[00:01.00]From the file'),
      'Saved inside the music file. Suzu shows this song’s .lrc file instead of this text.',
    ),
    (
      const SongLyricsFiles(embeddedTimedLines: [TimedLyricText(startMs: 1000, text: 'Timed')]),
      'Saved inside the music file. Suzu shows this song’s timed lyrics instead of this text.',
    ),
    (const SongLyricsFiles(lrcFileText: ' '), 'Plain text, saved inside the music file.'),
  ]) {
    testWidgets('the lyrics field says which lyrics the song shows: $help', (tester) async {
      final ids = await phone.seed([
        {
          'TITLE': ['One'],
          'LYRICS': ['La la'],
        },
      ]);
      await openEditor(
        tester,
        ids,
        extra: [
          lyricsFilesServiceProvider.overrideWithValue(
            FakeSongLyricsService(lyricsByMediaStoreId: {1: files}),
          ),
        ],
      );
      await tester.scrollUntilVisible(
        field('Lyrics'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(help), findsOneWidget);
    });
  }

  testWidgets('several songs: keep each cover, remove them, and mixed lyrics', (tester) async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
        'LYRICS': ['La la'],
      },
      {
        'TITLE': ['Two'],
      },
    ]);
    phone.files.pictures[1] = [
      FilePicture(bytes: Uint8List.fromList([1]), mimeType: 'image/jpeg'),
    ];
    await openEditor(tester, ids);
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Keep each song’s cover'), 200, scrollable: list);
    expect(find.text('1 of 2 songs have one'), findsOneWidget);
    await tester.ensureVisible(find.text('Remove the cover'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove the cover'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(field('Lyrics'), 200, scrollable: list);
    expect(find.text('1 of 2 songs have lyrics. Type to replace them on all 2.'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Save changes to this file?'), findsOneWidget);
    expect(find.text('Cover · 1 song'), findsOneWidget);
    expect(find.text('Removed. The default cover shows.'), findsOneWidget);
  });

  testWidgets('without the bridge picture calls the Cover section is hidden', (tester) async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    phone.files.canEditCovers = false;
    await openEditor(tester, ids);
    expect(find.text('Cover'), findsNothing);
    expect(find.text('Choose an image…'), findsNothing);
    await tester.scrollUntilVisible(
      field('Lyrics'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  });

  testWidgets('the Save pill is 44 high and 20 from the screen edge (design 12 + 8)', (
    tester,
  ) async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    await openEditor(tester, ids);
    final screenWidth = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final save = tester.getRect(find.widgetWithText(PillButton, 'Save'));
    expect(screenWidth - save.right, 20);
    expect(save.height, greaterThanOrEqualTo(tagEditorButtonHeight));
  });

  testWidgets('Back with unsaved changes asks first', (tester) async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    await openEditor(tester, ids);
    await tester.enterText(field('Title'), 'Two');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Discard your changes?'), findsOneWidget);
    expect(
      find.text('The changes to this song are not saved. The files stay as they are.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.byType(TagEditorPage), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(TagEditorPage), findsNothing);
    expect(phone.files.files[1]!['TITLE'], ['One']);
  });

  testWidgets('no backup folder: nothing is written, choose one, then save', (tester) async {
    phone = TagEditorPhone(hasBackupFolder: false);
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
    ]);
    var picks = 0;
    await openEditor(
      tester,
      ids,
      extra: [
        tagEditorSeamsProvider.overrideWithValue(
          TagEditorSeams(
            chooseBackupFolder: () async {
              picks++;
              // As Settings › Backup's picker does: save the folder through the settings store.
              final store = ProviderScope.containerOf(
                tester.element(find.byType(TagEditorPage)),
                listen: false,
              ).read(backupSettingsStoreProvider);
              final settings = await store.read();
              await store.save(
                settings.copyWith(
                  folder: () => (treeUri: TagEditorPhone.backupFolderUri, label: 'Backups'),
                ),
              );
              return true;
            },
          ),
        ),
      ],
    );
    expect(
      find.textContaining('copied to your backup folder. You choose that folder when you save.'),
      findsOneWidget,
    );
    await tester.enterText(field('Title'), 'Two');
    await tester.pumpAndSettle();
    // Save goes straight to the folder sheet: the confirm sheet would name a backup file with
    // no folder (review R1-B02: "To /tags-….zip").
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Choose a backup folder first'), findsOneWidget);
    expect(find.text('Save changes to this file?'), findsNothing);
    expect(phone.files.files[1]!['TITLE'], ['One']);

    await tester.tap(find.text('Choose folder'));
    await tester.pumpAndSettle();
    expect(picks, 1);
    expect(find.text('Save changes to this file?'), findsOneWidget);
    expect(find.textContaining('To Backups/tags-'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await pumpMessage(tester);
    expect(find.text('Saved. The old tags are backed up.'), findsOneWidget);
    expect(phone.files.files[1]!['TITLE'], ['Two']);
  });

  testWidgets('entry points at 200% text: the song menu and the album page pill', (tester) async {
    final ids = await phone.seed([
      {
        'TITLE': ['One'],
      },
      {
        'TITLE': ['Two'],
      },
    ]);
    final calls = <(List<int>, String?)>[];
    usePhoneWindow(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...phone.overrides,
          libraryServiceProvider.overrideWithValue(FakeLibraryService()),
          songActionsProvider.overrideWithValue(
            SongActions(editTags: (context, songIds, {listName}) => calls.add((songIds, listName))),
          ),
        ],
        child: themedApp(
          SongListPage(
            title: 'Album A',
            group: SongGroup(name: 'Album A', songIds: ids),
            kind: SongListKind.album,
          ),
          textScale: largeTextScale,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit tags'));
    await tester.pumpAndSettle();
    expect(calls.single.$1, ids);
    expect(calls.single.$2, 'Album A');

    await tester.tap(find.byTooltip('More for One'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit tags').last);
    await tester.pumpAndSettle();
    expect(calls.last.$1, [ids.first]);
    expect(calls.last.$2, isNull);
  });
}
