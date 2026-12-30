import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/data/chords/known_progressions.dart';
import 'package:music_player/data/chords/progression_numbers.dart';
import 'package:music_player/shared/progressions/progression_facts.dart';

import '../../data/chords/library_progressions_kit.dart';

KnownProgression _known(
  String name,
  ProgressionGroup group, {
  Set<ProgressionGroup> alsoIn = const {},
  bool hasUsualName = true,
}) => KnownProgression(
  name: name,
  group: group,
  alsoIn: alsoIn,
  hasUsualName: hasUsualName,
  steps: const [],
);

void main() {
  const ProgressionGroup pop = ProgressionGroup.pop;
  const ProgressionGroup cityPop = ProgressionGroup.cityPop;
  const ProgressionGroup jazz = ProgressionGroup.jazz;
  const ProgressionGroup classical = ProgressionGroup.classical;

  final known = [
    _known('circle', jazz, alsoIn: {classical, pop}),
    _known('turnaround', jazz, alsoIn: {cityPop}),
    _known('turnaround', jazz, alsoIn: {cityPop}),
    _known('descent', cityPop),
    _known('axis', pop),
    _known('loop', pop, hasUsualName: false),
  ];
  Map<ProgressionGroup, List<String>> named(Set<ProgressionGroup> picked) => {
    for (final MapEntry(:key, :value) in progressionListsOf(known, picked: picked).named.entries)
      key: [for (final progression in value) progression.name],
  };

  test('without a pick each stands once, in its main group', () {
    expect(named({}), {
      jazz: ['circle', 'turnaround'],
      cityPop: ['descent'],
      pop: ['axis'],
    });
    expect(progressionListsOf(known).loops, hasLength(1));
  });

  test('one of several genres stands in its main one when that is picked', () {
    expect(named({cityPop, jazz}), {
      jazz: ['circle', 'turnaround'],
      cityPop: ['descent'],
    });
  });

  test('else in the first picked one in the order of the page', () {
    expect(named({cityPop}), {
      cityPop: ['turnaround', 'descent'],
    });
    expect(named({classical, pop}), {
      pop: ['circle', 'axis'],
    });
    expect(named({classical}), {
      classical: ['circle'],
    });
  });

  test('loops without a name come with Pop', () {
    expect(progressionListsOf(known, picked: {pop, jazz}).loops, hasLength(1));
    expect(progressionListsOf(known, picked: {jazz}).loops, isEmpty);
  });

  test('no pick of two genres shows one of the real ones twice or leaves one out', () {
    for (final one in ProgressionGroup.values) {
      for (final other in ProgressionGroup.values) {
        final lists = progressionListsOf(realKnownProgressions, picked: {one, other});
        final shown = [
          for (final progression in [
            ...lists.named.values.expand((group) => group),
            ...lists.loops,
          ])
            progression.name,
        ];
        expect(shown.toSet(), hasLength(shown.length));
        expect(shown.toSet(), {
          for (final progression in realKnownProgressions)
            if ({progression.group, ...progression.alsoIn}.intersection({one, other}).isNotEmpty)
              progression.name,
        });
      }
    }
  });

  test('two with the same numbers never look the same', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final lists = progressionListsOf(realKnownProgressions);
    final differencesByNumbers = <String, List<String?>>{};
    for (final progression in [...lists.named.values.expand((group) => group), ...lists.loops]) {
      for (final numbers in progressionFormsOf(progression.name, realKnownProgressions).major) {
        differencesByNumbers
            .putIfAbsent(numbers.join('-'), () => [])
            .add(progressionDifference(l10n, progression));
      }
    }
    for (final MapEntry(key: numbers, value: differences) in differencesByNumbers.entries) {
      expect(differences.toSet(), hasLength(differences.length), reason: numbers);
    }
  });

  test('most songs first, then A to Z, with accents and numbers where people look for them', () {
    List<String> sorted(List<String> names, [Map<String, int> songCounts = const {}]) =>
        sortedBySongs(names, idOf: (name) => name, nameOf: (name) => name, songCounts: songCounts);
    expect(
      sorted(['Lament', 'Folia', 'Axis', 'Canon', 'Blues'], {'Folia': 2, 'Canon': 9, 'Blues': 2}),
      [
        'Canon', 'Blues', 'Folia', 'Axis', 'Lament', //
      ],
    );
    expect(sorted(['Zwei', 'Äolisch', 'blues', '12-bar', '8-bar', 'Canon']), [
      '8-bar', '12-bar', 'Äolisch', 'blues', 'Canon', 'Zwei', //
    ]);
    expect(sorted(['1-5-4', '1-3-6-4', '1-4-5-4']), ['1-3-6-4', '1-4-5-4', '1-5-4']);
  });
}
