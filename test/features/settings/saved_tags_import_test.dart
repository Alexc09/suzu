import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/settings/saved_tags_file_picker.dart';
import 'package:music_player/features/settings/saved_tags_import_view_model.dart';

import '../../data/saved_tags_test.dart' show savedTagsFile, songEntry;
import '../../data/test_kit.dart';

class FakeTagsFilePicker implements SavedTagsFilePicker {
  String? text;
  int pickCount = 0;

  @override
  Future<PickedTagsFile?> pick() async {
    pickCount++;
    final content = text;
    if (content == null) return null;
    return (path: null, readBytes: () async => utf8.encode(content));
  }
}

void main() {
  late AppDatabase db;
  late FakeTagsFilePicker picker;
  late ProviderContainer container;

  setUp(() async {
    db = inMemoryDatabase();
    await seedSongs(db, [
      scannedSong(1, fileName: 'a.mp3'),
      scannedSong(2, fileName: 'b.mp3'),
    ]);
    picker = FakeTagsFilePicker();
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        savedTagsFilePickerProvider.overrideWithValue(picker),
      ],
    );
    container.listen(savedTagsImportProvider, (_, _) {});
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  test('backing out of the file picker changes nothing', () async {
    await container.read(savedTagsImportProvider.notifier).pickAndImport();
    expect(picker.pickCount, 1);
    expect(container.read(savedTagsImportProvider), isA<SavedTagsImportIdle>());
  });

  test('an import reports matched and unmatched songs', () async {
    picker.text = savedTagsFile([
      songEntry('Music/Test/', 'a.mp3'),
      songEntry('Music/Test/', 'b.mp3'),
      songEntry('Music/Other/', 'not here.mp3'),
    ]);

    await container.read(savedTagsImportProvider.notifier).pickAndImport();

    final done = container.read(savedTagsImportProvider) as SavedTagsImportDone;
    expect(done.report.matchedSongCount, 2);
    expect(done.report.unmatchedEntryCount, 1);
    expect(await db.select(db.songAnalysis).get(), hasLength(2));
  });

  test(
    'a file that is not a saved-tags file fails clearly and writes nothing',
    () async {
      picker.text = '{"hello": 1}';

      await container.read(savedTagsImportProvider.notifier).pickAndImport();

      expect(
        container.read(savedTagsImportProvider),
        isA<SavedTagsImportFailed>().having(
          (s) => s.problem,
          'problem',
          SavedTagsImportProblem.notATagsFile,
        ),
      );
      expect(await db.select(db.songAnalysis).get(), isEmpty);
    },
  );
}
