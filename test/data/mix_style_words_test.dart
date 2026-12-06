import 'package:flutter_test/flutter_test.dart';
import 'package:music_player/data/database/enums.dart';
import 'package:music_player/data/logic/mix_guesses.dart';
import 'package:music_player/data/logic/sound_mixes.dart';

void main() {
  const kpop = MixGuess(LabelKind.style, 'Pop---K-pop', 9);
  const trance = MixGuess(LabelKind.style, 'Electronic---Trance', 7);
  const ballad = MixGuess(LabelKind.style, 'Pop---Ballad', 6);

  MixStyleInput mix(int index, MixMood mood, List<MixGuess> styles) =>
      (mixIndex: index, mood: mood, styles: styles);

  test('two mixes of the same mood get different styles; a mix alone in its mood gets none', () {
    final words = mixStyleWords([
      mix(2, MixMood.energetic, [kpop, trance]),
      mix(0, MixMood.energetic, [kpop]),
      mix(1, MixMood.calm, [ballad]),
    ]);
    // Mix 0 comes first (mixIndex order) and takes K-pop; mix 2 takes its next free style.
    expect(words[0], kpop);
    expect(words[2], trance);
    expect(words.containsKey(1), isFalse);
  });

  test('a mix with no free style keeps the mood alone', () {
    final words = mixStyleWords([
      mix(0, MixMood.energetic, [kpop]),
      mix(1, MixMood.energetic, [kpop]),
      mix(2, MixMood.energetic, []),
    ]);
    expect(words, {0: kpop});
  });
}
