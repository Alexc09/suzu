import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/shared/song_lists/progression_words.dart';

import '../../data/chords/library_progressions_kit.dart';
import '../../data/chords/own_progressions_kit.dart';

void main() {
  final l10n = AppLocalizationsEn();
  final rainyDay = ownProgression('Rainy day', ['1', 'b7*', '#4']);
  final all = [rainyDay.asKnown, ...realKnownProgressions];

  test('one of the user shows as typed, with their name', () {
    expect(progressionLine(l10n, rainyDay.id, all), '1-♭7-♯4 · Rainy day');
    expect(spokenProgressionLine(l10n, rainyDay.id, all), '1, flat 7, sharp 4, Rainy day');
  });

  test('a deleted one is called so', () {
    expect(progressionLine(l10n, rainyDay.id, realKnownProgressions), 'Deleted progression');
    expect(spokenProgressionLine(l10n, rainyDay.id, realKnownProgressions), 'Deleted progression');
  });

  test('no two of the app read the same', () {
    expect(progressionLine(l10n, 'loop-1-3-6m-4', all), '1-3-6-4 · major 3');
    expect(progressionLine(l10n, 'loop-1-3m-6m-4', all), '1-3-6-4 · minor 3');
    expect(spokenProgressionLine(l10n, 'loop-1-3m-6m-4', all), '1, 3, 6, 4, minor 3');
    expect(progressionLine(l10n, 'loop-1-3m-4-5', all), '1-3-4-5');
    final ids = {for (final progression in realKnownProgressions) progression.name};
    expect({for (final id in ids) progressionLine(l10n, id, all)}, hasLength(ids.length));
  });
}
