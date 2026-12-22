import 'dart:convert';

import 'package:flutter/services.dart' show PlatformException, Uint8List;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/app_database.dart';
import 'package:music_player/data/providers.dart';
import 'package:music_player/features/settings/saved_tags_file_picker.dart';
import 'package:music_player/features/settings/saved_tags_import_view_model.dart';
import 'package:music_player/platform/file_picker_service.dart';

import '../../data/saved_tags_test.dart' show savedTagsFile, songEntry;
import '../../data/test_kit.dart';

class FakeTagsFilePicker implements SavedTagsFilePicker {
  String? text;

  /// Instead of [text].
  Uint8List? bytes;

  /// Thrown when Android's picker opens.
  Exception? pickError;

  /// Thrown when the file is read.
  Exception? readError;
  int pickCount = 0;

  @override
  Future<PickedTagsFile?> pick() async {
    pickCount++;
    if (pickError != null) throw pickError!;
    final content = bytes ?? (text == null ? null : utf8.encode(text!));
    if (content == null) return null;
    return (readBytes: () async => readError == null ? content : throw readError!);
  }
}

void main() {
  late AppDatabase db;
  late FakeTagsFilePicker picker;
  late ProviderContainer container;

  setUp(() async {
    db = inMemoryDatabase();
    await seedSongs(db, [scannedSong(1, fileName: 'a.mp3'), scannedSong(2, fileName: 'b.mp3')]);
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

  test('a file that is not a saved-tags file fails clearly and writes nothing', () async {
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
  });

  test('a database error ends the import with a message and saves nothing', () async {
    picker.text = savedTagsFile([songEntry('Music/Test/', 'a.mp3')]);
    await db.customStatement('ALTER TABLE song_analysis RENAME TO away');

    await container.read(savedTagsImportProvider.notifier).pickAndImport();
    expect(
      container.read(savedTagsImportProvider),
      isA<SavedTagsImportFailed>().having(
        (s) => s.problem,
        'problem',
        SavedTagsImportProblem.unreadable,
      ),
    );

    await db.customStatement('ALTER TABLE away RENAME TO song_analysis');
    expect(await db.select(db.songAnalysis).get(), isEmpty);
    container.read(savedTagsImportProvider.notifier).dismissResult();
    await container.read(savedTagsImportProvider.notifier).pickAndImport();
    expect(container.read(savedTagsImportProvider), isA<SavedTagsImportDone>());
  });

  test('a file that is no text is not a saved-tags file', () async {
    picker.bytes = Uint8List.fromList([0xff, 0xd8, 0xff, 0xe0]);
    await container.read(savedTagsImportProvider.notifier).pickAndImport();
    expect(
      (container.read(savedTagsImportProvider) as SavedTagsImportFailed).problem,
      SavedTagsImportProblem.notATagsFile,
    );
  });

  test('a picker that fails, or a file too big, ends the import with a message', () async {
    Future<SavedTagsImportProblem> problem() async {
      await container.read(savedTagsImportProvider.notifier).pickAndImport();
      return (container.read(savedTagsImportProvider) as SavedTagsImportFailed).problem;
    }

    picker.pickError = PlatformException(code: 'explorer_not_found');
    expect(await problem(), SavedTagsImportProblem.unreadable);
    picker
      ..pickError = null
      ..text = ''
      ..readError = const PickedFileTooBigException('film.mkv');
    expect(await problem(), SavedTagsImportProblem.unreadable);
  });

  test('a file that Android no longer gives ends the import with a message', () async {
    picker.readError = PlatformException(code: 'gone');
    picker.text = '';
    await container.read(savedTagsImportProvider.notifier).pickAndImport();
    expect(container.read(savedTagsImportProvider), isA<SavedTagsImportFailed>());
  });
}
