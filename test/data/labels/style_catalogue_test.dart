import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/labels/style_catalogue.dart';
import 'package:music_player/data/logic/labels.dart';

/// An asset bundle that has no files.
class _EmptyBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw FlutterError('no asset $key');
}

void main() {
  group('the shipped file', () {
    final result = parseStyleCatalogue(
      File(styleCatalogueAssetPath).readAsStringSync(),
    );

    test('has the AI model\'s 400 styles and nothing wrong', () {
      expect(result.problems, isEmpty);
      expect(result.styles, hasLength(400));
    });

    test('uses the same short names as the label rules', () {
      expect(result.styles, contains('Electronic---Trip Hop'));
      expect(result.styles, contains('Hip Hop---Trip Hop'));
      final shortNames = {
        for (final style in result.styles) shortStyleName(style),
      };
      expect(shortNames, contains('Trip Hop'));
      expect(
        shortNames.length,
        lessThan(400),
        reason: 'some styles sit under two groups',
      );
    });
  });

  test('bad entries are skipped and named', () {
    final result = parseStyleCatalogue(
      '{"styles": ["Rock---Ska", 3, "Ska", "Rock---Ska", "---Ska", "Reggae---Ska"]}',
    );
    expect(result.styles, ['Rock---Ska', 'Reggae---Ska']);
    expect(result.problems, hasLength(4));
  });

  test('a file of the wrong shape gives no styles', () {
    expect(parseStyleCatalogue('[1, 2]').styles, isEmpty);
    expect(
      parseStyleCatalogue('{').problems.single,
      startsWith('not valid JSON'),
    );
  });

  test('a missing file gives an empty list, not a crash', () async {
    expect(await loadStyleCatalogue(_EmptyBundle()), isEmpty);
  });
}
