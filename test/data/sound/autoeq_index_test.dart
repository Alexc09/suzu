import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/config/tuning.dart';
import 'package:music_player/data/sound/autoeq_index.dart';
import 'package:music_player/data/sound/autoeq_loader.dart';
import 'package:music_player/platform/models.dart';

import 'autoeq_fixture.dart';

void main() {
  final index = AutoEqIndex.parse(autoEqFixture);

  test('reads each model and its filters; a bad model is skipped', () {
    expect(index.models.map((m) => m.id), ['o-hd-600', 'c-hd-600', 'o-buds', 'o-thd']);
    final hd600 = index.byId('o-hd-600')!;
    expect(
      (hd600.name, hd600.source, hd600.fit),
      ('Sennheiser HD 600', 'oratory1990', AutoEqFit.overEar),
    );
    expect(
      hd600.filters.first,
      const EqFilter(type: EqFilterType.lowShelf, frequencyHz: 105, gainDb: 6.5, q: 0.7),
    );
    expect(hd600.filters.last.type, EqFilterType.highShelf);
    expect(index.byId('o-thd')!.fit, AutoEqFit.earbud);
  });

  test('a file without models is not a database', () {
    expect(() => AutoEqIndex.parse('{"models": 3}'), throwsFormatException);
  });

  group('search', () {
    List<String> ids(String query) => [for (final m in index.search(query)) m.id];

    test('every word must match, accents and case ignored', () {
      expect(ids('sennheiser 600'), ['c-hd-600', 'o-hd-600']);
      expect(ids('CAFE'), ['o-buds']);
      expect(ids('café buds'), ['o-buds']);
      expect(ids('crinacle hd'), ['c-hd-600']);
      expect(ids('nothing like this'), isEmpty);
      expect(ids('   '), isEmpty);
    });

    test('spaces and hyphens of a model may be left out', () {
      for (final query in ['hd600', 'HD-600', 'sennheiser hd600', 'sennheiserhd600']) {
        expect(ids(query), ['c-hd-600', 'o-hd-600'], reason: query);
      }
      expect(ids('d600'), isEmpty, reason: 'from the start of a word');
      expect(ids('hd6000'), isEmpty);
    });

    test('matches at the start of a word come before matches inside a word', () {
      expect(ids('hd'), ['c-hd-600', 'o-hd-600', 'o-thd']);
    });
  });

  test('popular models come in the given order; unknown ids are left out', () {
    expect(index.byIds(['o-buds', 'gone', 'o-hd-600']).map((m) => m.id), ['o-buds', 'o-hd-600']);
  });

  test('the loader reads the asset and parses it in a background isolate', () async {
    final loaded = await loadAutoEqIndex(FixtureBundle({AutoEqIndex.assetPath: autoEqFixture}));
    expect(loaded.models, hasLength(4));
  });

  group('content of the bundled database and the popular ids', () {
    final bundled = AutoEqIndex.parse(File(AutoEqIndex.assetPath).readAsStringSync());
    final tuning = Tuning.parse(File(Tuning.assetPath).readAsStringSync()).tuning.sound;

    test('every model reads (no entry is skipped)', () {
      final raw = jsonDecode(File(AutoEqIndex.assetPath).readAsStringSync()) as Map;
      expect(bundled.models, hasLength((raw['models'] as List).length));
    });

    test('a model typed without its space or hyphen is found', () {
      for (final (typed, name) in [
        ('hd600', 'Sennheiser HD 600'),
        ('sony wh1000xm4', 'Sony WH-1000XM4'),
      ]) {
        expect(bundled.search(typed).map((model) => model.name), contains(name), reason: typed);
      }
    });

    test('every popular id in tuning.json is in the database', () {
      expect(tuning.autoEqPopularIds, isNotEmpty);
      final missing = tuning.autoEqPopularIds.where((id) => bundled.byId(id) == null);
      expect(missing, isEmpty);
    });
  });
}
