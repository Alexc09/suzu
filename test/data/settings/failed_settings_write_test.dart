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

/// A change that could not be saved: the next write saves it, or it is taken back.
void main() {
  test('a failed change stays, and the next write of any setting saves it', () async {
    final store = _Store({'theme': 'light'}, failing: {1});
    final settings = KeyValueSettings(store);
    await expectLater(settings.write('theme', 'sky'), throwsA(isA<FileSystemException>()));
    await settings.write('other', 2);
    expect(store.saved, {'theme': 'sky', 'other': 2});
  });

  test('taking back: a newer change with the same value stays', () async {
    final store = _Store({'isOn': false}, failing: {1})..gate = Completer();
    final settings = KeyValueSettings(store);
    final fails = expectLater(
      settings.write('isOn', true, orTakeBack: true),
      throwsA(isA<FileSystemException>()),
    );
    final second = settings.write('isOn', true);
    store.gate!.complete();
    await fails;
    await second;
    expect(store.saved, {'isOn': true});
  });

  test('taken back, a later write does not save it', () async {
    final store = _Store({'sort': 'title', 'gone': 1}, failing: {1});
    final settings = KeyValueSettings(store);
    await expectLater(
      settings.writeAll({'sort': 'artist', 'gone': null, 'new': true}, orTakeBack: true),
      throwsA(isA<FileSystemException>()),
    );
    expect(await settings.readAll(), {'sort': 'title', 'gone': 1});
    await settings.write('other', 2);
    expect(store.saved, {'sort': 'title', 'gone': 1, 'other': 2});
  });

  test('a newer change of the same key stays when the one before it fails', () async {
    final store = _Store({'sort': 'title'}, failing: {1})..gate = Completer();
    final settings = KeyValueSettings(store);
    final first = settings.write('sort', 'artist', orTakeBack: true);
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
        expectLater(
          settings.write('sort', value, orTakeBack: true),
          throwsA(isA<FileSystemException>()),
        ),
    ];
    store.gate!.complete();
    await Future.wait(fails);
    expect(await settings.read('sort'), 'title');
  });
}
