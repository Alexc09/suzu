import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/settings/key_value_settings.dart';
import 'package:music_player/data/settings/settings_store.dart';

/// Write number [failing] fails, once [gate] lets it.
class _Store extends InMemorySettingsStore {
  _Store(super.initial, {required this.failing});

  final Set<int> failing;
  Completer<void>? gate;
  int _count = 0;

  @override
  Future<void> write(Map<String, Object?> settings) async {
    final number = ++_count;
    await gate?.future;
    if (failing.contains(number)) throw const FileSystemException('full');
    await super.write(settings);
  }
}

/// A change that could not be saved is not kept in memory either: the app says "Nothing was changed".
void main() {
  test('a failed change is taken back, and a later write does not save it', () async {
    final store = _Store({'sort': 'title', 'gone': 1}, failing: {1});
    final settings = KeyValueSettings(store);
    await expectLater(
      settings.writeAll({'sort': 'artist', 'gone': null, 'new': true}),
      throwsA(isA<FileSystemException>()),
    );
    expect(await settings.readAll(), {'sort': 'title', 'gone': 1});
    await settings.write('other', 2);
    expect(store.saved, {'sort': 'title', 'gone': 1, 'other': 2});
  });

  test('a newer change of the same key stays when the one before it fails', () async {
    final store = _Store({'sort': 'title'}, failing: {1})..gate = Completer();
    final settings = KeyValueSettings(store);
    final first = settings.write('sort', 'artist');
    final second = settings.write('sort', 'album');
    final firstFails = expectLater(first, throwsA(isA<FileSystemException>()));
    store.gate!.complete();
    await firstFails;
    await second;
    expect(await settings.read('sort'), 'album');
    expect(store.saved, {'sort': 'album'});
  });

  test('two failed changes of one key: what is on the disk counts', () async {
    final store = _Store({'sort': 'title'}, failing: {1, 2})..gate = Completer();
    final settings = KeyValueSettings(store);
    final fails = [
      for (final value in ['artist', 'album'])
        expectLater(settings.write('sort', value), throwsA(isA<FileSystemException>())),
    ];
    store.gate!.complete();
    await Future.wait(fails);
    expect(await settings.read('sort'), 'title');
  });
}
