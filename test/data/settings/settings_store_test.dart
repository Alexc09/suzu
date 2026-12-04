import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/settings/settings_store.dart';

// Copied from test/features/settings/app_settings_test.dart ("JSON file
// store"), run against the copy in lib/data/settings.
void main() {
  group('JSON file store', () {
    late Directory folder;
    setUp(
      () async =>
          folder = await Directory.systemTemp.createTemp('settings_test'),
    );
    tearDown(() => folder.delete(recursive: true));

    test('writes and reads back', () async {
      final store = JsonFileSettingsStore(folder: () async => folder);
      expect(await store.read(), isEmpty);
      await store.write({'aiEnabled': false});
      expect(await store.read(), {'aiEnabled': false});
    });

    test('a damaged file reads as no settings instead of failing', () async {
      await File(
        '${folder.path}/${JsonFileSettingsStore.fileName}',
      ).writeAsString('{not json');
      expect(
        await JsonFileSettingsStore(folder: () async => folder).read(),
        isEmpty,
      );
    });
  });

  test('the in-memory store counts writes and returns copies', () async {
    final store = InMemorySettingsStore({'a': 1});
    final read = await store.read();
    read['a'] = 2;
    expect(await store.read(), {'a': 1});
    await store.write({'b': true});
    expect(store.saved, {'b': true});
    expect(store.writeCount, 1);
  });
}
