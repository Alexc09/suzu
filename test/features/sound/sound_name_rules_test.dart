import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/features/sound/effects/sound_name_rules.dart';

void main() {
  const rules = SoundNameRules(
    ownNames: ['Gym', '夜のドライブ'],
    readyMadeNames: ['Nightcore'],
    mostLength: 30,
  );
  String numbered(String name, int number) => '$name $number';

  test('a used name is refused in any capitals and with any spaces', () {
    expect(
      rules.problemOf('  gYM '),
      isA<OwnSoundNameTaken>().having((p) => p.name, 'name', 'Gym'),
    );
    expect(rules.problemOf('夜のドライブ'), isA<OwnSoundNameTaken>());
    expect(rules.problemOf('nightcore'), isA<ReadyMadeSoundName>());
    expect(rules.problemOf(' \t '), isA<EmptySoundName>());
    expect(rules.problemOf('Gym at home'), isNull);
    expect(SoundNameRules.tidy('  Gym   at  home '), 'Gym at home');
  });

  test('the first free name counts up from 2', () {
    expect(rules.firstFree('My sound', numbered), 'My sound');
    expect(rules.firstFree('Gym', numbered), 'Gym 2');
    const more = SoundNameRules(ownNames: ['Gym', 'gym 2'], readyMadeNames: [], mostLength: 30);
    expect(more.firstFree('Gym', numbered), 'Gym 3');
  });

  test('a first name is never longer than a name may be, and never cuts a letter in two', () {
    final long = '가' * 29 + '👨‍👩‍👧';
    final full = SoundNameRules(ownNames: [long], readyMadeNames: const [], mostLength: 30);
    expect(SoundNameRules.lengthOf(long), 30);
    expect(full.firstFree(long, numbered), '${'가' * 28} 2');
    expect(SoundNameRules.lengthOf(full.firstFree('My $long', numbered)), 30);
  });
}
