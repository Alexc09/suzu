part of 'tuning.dart';

/// Long files that hold many songs (design §1k): such a file shows "Mix" instead of one tempo and
/// key (lib/data/logic/long_mix.dart).
class LongMixTuning {
  const LongMixTuning({
    this.minMinutes = 20,
    this.mixWords = defaultMixWords,
    this.wholeMixWords = defaultWholeMixWords,
  });

  factory LongMixTuning._read(_Reader r) {
    const d = LongMixTuning();
    return LongMixTuning(
      minMinutes: r.integer('minMinutes', d.minMinutes, min: 1, max: 600),
      mixWords: r.words('mixWords', d.mixWords),
      wholeMixWords: r.words('wholeMixWords', d.wholeMixWords),
    );
  }

  /// A file counts as long, and can be a mix, only when it is longer than this many minutes.
  final int minMinutes;

  /// A long file is a mix when its title or file name holds one of these, in any case, anywhere
  /// (so "ChillJazzMix" counts).
  final List<String> mixWords;

  /// Like [mixWords], but only as a whole word, with no letter or digit next to it, because they
  /// are short and hide inside other words ("ost" in "most").
  final List<String> wholeMixWords;

  static const List<String> defaultMixWords = [
    'mix', 'medley', 'playlist', 'bgm', 'album', 'collection', 'compilation', 'hour', //
    '1h', '2h', 'study', 'sleep', 'relax', 'lullaby', 'piano cover', 'nonstop', 'non-stop', //
    'best of', 'メドレー', 'ミックス', '作業用', '睡眠', 'まとめ', '詰め合わせ', '플레이리스트', //
    '모음', '메들리', '믹스', '合集',
  ];
  static const List<String> defaultWholeMixWords = ['ost'];

  Duration get minLength => Duration(minutes: minMinutes);
}
