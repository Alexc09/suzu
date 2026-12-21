import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/core/l10n/app_localizations_en.dart';
import 'package:music_player/features/home/home_mix_title.dart';
import 'package:music_player/features/home/home_state.dart';

HomeMixRow _mix(List<String> names, {int songCount = 12}) => HomeMixRow(
  mixIndex: 0,
  mood: MixMood.calm,
  names: names,
  songCount: songCount,
  songs: const [],
);

void main() {
  final l10n = AppLocalizationsEn();

  test('a mix title names its songs, with "& more" when there are others', () {
    expect(
      homeMixTitle(l10n, _mix(['Paper Lanterns', 'Ember Road'])),
      'Calm · Paper Lanterns, Ember Road & more',
    );
    expect(homeMixTitle(l10n, _mix(['Paper Lanterns'], songCount: 1)), 'Calm · Paper Lanterns');
  });

  test('a mix with no name is the mood alone, never "Calm ·  & more"', () {
    expect(homeMixTitle(l10n, _mix(const [])), 'Calm');
  });

  test('"Playing from" names a mix by its mood only, without its songs', () {
    final mix = _mix(['Paper Lanterns', 'Ember Road']);
    expect(homeMixMoodName(l10n, mix), 'Calm');
    final withStyle = HomeMixRow(
      mixIndex: 1,
      mood: MixMood.calm,
      styleWord: 'Soundtrack',
      names: const ['Paper Lanterns'],
      songCount: 12,
      songs: const [],
    );
    expect(homeMixMoodName(l10n, withStyle), 'Calm Soundtrack');
  });
}
