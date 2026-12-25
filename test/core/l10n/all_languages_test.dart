import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';

/// Checks over the ARB files of all languages against the English one.
void main() {
  final english = _texts('en');
  final others = [
    for (final locale in AppLocalizations.supportedLocales)
      if (locale.languageCode != 'en') locale.languageCode,
  ];

  test('every ARB file is a language of the app', () {
    final files = {
      for (final file in Directory(_folder).listSync())
        ?RegExp(r'app_(\w+)\.arb$').firstMatch(file.path)?.group(1),
    };
    expect(files, {'en', ...others});
    expect(others, hasLength(10));
  });

  for (final language in others) {
    group(language, () {
      final texts = _texts(language);

      test('has every text, and none that English lacks', () {
        expect(texts.keys.toSet(), english.keys.toSet());
        expect(texts.values.where((text) => text.trim().isEmpty), isEmpty);
      });

      test('uses the placeholders of the English text, and its choices', () {
        for (final MapEntry(:key, value: text) in texts.entries) {
          final own = _Message.parse(text), source = _Message.parse(english[key]!);
          expect(own.names, source.names, reason: '$key: $text');
          expect(own.choices('select'), source.choices('select'), reason: '$key: $text');
        }
      });
    });
  }

  test('every Russian count has the forms for 1, 2 and 5', () {
    for (final MapEntry(:key, value: text) in _texts('ru').entries) {
      for (final forms in _Message.parse(text).choices('plural').values) {
        expect(forms, containsAll(['one', 'few', 'many', 'other']), reason: '$key: $text');
      }
    }
  });

  test('Russian counts 1, 2, 5, 11 and 21 songs', () {
    final russian = lookupAppLocalizations(const Locale('ru'));
    expect(
      [
        for (final count in [1, 2, 5, 11, 21, 22, 25]) russian.songCount(count),
      ],
      ['1 песня', '2 песни', '5 песен', '11 песен', '21 песня', '22 песни', '25 песен'],
    );
  });

  test('the texts of a language are made only for the picked one, and for its own name', () {
    // Each class holds the texts of one language. `AppLocalizations.delegate` makes the picked
    // one; anything else that makes them must be on this list for a reason.
    final makers = {
      for (final file in Directory('lib').listSync(recursive: true).whereType<File>())
        if (file.path.endsWith('.dart') && !file.path.contains('app_localizations'))
          if (_makesTexts.hasMatch(file.readAsStringSync())) file.path,
    };
    expect(makers, {
      'lib/app/car/car_library_sync.dart', // The picked language, for the car.
      // "Playing from", only when it is not in the language shown: which one was it?
      'lib/app/wiring/playing_list_words.dart',
      'lib/features/settings/app_languages.dart', // Each language's own name, on its page.
    });
  });
}

const String _folder = 'lib/core/l10n';

final RegExp _makesTexts = RegExp(r'lookupAppLocalizations\(|AppLocalizations[A-Z][a-z]\(');

/// The texts of [language] by key, without the notes for translators.
Map<String, String> _texts(String language) => {
  for (final MapEntry(:key, :value)
      in (jsonDecode(File('$_folder/app_$language.arb').readAsStringSync()) as Map<String, dynamic>)
          .entries)
    if (!key.startsWith('@')) key: value as String,
};

/// The placeholders of one ICU text: `{name}`, `{count, plural, one{…} other{…}}` and
/// `{kind, select, …}`, also those inside a branch.
class _Message {
  _Message._(this._text) {
    _readText();
  }

  factory _Message.parse(String text) => _Message._(text);

  final String _text;
  int _at = 0;

  final Set<String> names = {};
  final Map<(String type, String name), Set<String>> _choices = {};

  /// The branches of each placeholder of [type], by its name.
  Map<String, Set<String>> choices(String type) => {
    for (final MapEntry(key: (ownType, name), value: branches) in _choices.entries)
      if (ownType == type) name: branches,
  };

  static final RegExp _placeholder = RegExp(r'\{\s*(\w+)\s*(?:\}|,\s*(plural|select)\s*,)');
  static final RegExp _branch = RegExp(r'\s*([\w=]+)\s*\{');
  static final RegExp _end = RegExp(r'\s*\}');

  /// Reads up to the "}" that ends this text, or to its end.
  void _readText() {
    while (_at < _text.length && _text[_at] != '}') {
      if (_text[_at] == '{') {
        _readPlaceholder();
      } else {
        _at++;
      }
    }
  }

  void _readPlaceholder() {
    final match = _placeholder.matchAsPrefix(_text, _at);
    if (match == null) throw FormatException('not a placeholder', _text, _at);
    _at = match.end;
    final name = match.group(1)!, type = match.group(2);
    names.add(name);
    if (type == null) return;
    final branches = _choices[(type, name)] ??= {};
    while (true) {
      final branch = _branch.matchAsPrefix(_text, _at);
      if (branch == null) break;
      branches.add(branch.group(1)!);
      _at = branch.end;
      _readText();
      _at++;
    }
    final end = _end.matchAsPrefix(_text, _at);
    if (end == null) throw FormatException('a choice without its end', _text, _at);
    _at = end.end;
  }
}
