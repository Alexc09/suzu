import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';

void main() {
  test('the Wrong? search hints give a whole example (R2-E06)', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    expect(l10n.tagFixSearchHint('style'), 'Type a style, like K-pop');
    expect(l10n.tagFixSearchHint('language'), 'Type a language, like Korean');
  });

  test('no "like …" example in the English wording is cut to 1 or 2 letters', () {
    final arb = jsonDecode(File('lib/core/l10n/app_en.arb').readAsStringSync()) as Map;
    // "like a live record" and "sound like it" are whole phrases, not cut examples.
    final cutExample = RegExp(
      r'like (?!(?:a|an) \p{L}|it(?!\p{L}))\p{L}{1,2}(?=[}.,!?\s]|$)',
      unicode: true,
    );
    expect(cutExample.hasMatch('Type a style, like K'), isTrue);
    expect(cutExample.hasMatch('Songs that sound like it'), isFalse);
    final cut = [
      for (final MapEntry(:key, :value) in arb.entries)
        if (!(key as String).startsWith('@') && value is String && cutExample.hasMatch(value))
          '$key: $value',
    ];
    expect(cut, isEmpty);
  });
}
