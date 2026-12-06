part of 'tuning.dart';

/// Fixing a wrong AI tag (lib/features/tag_fixes/).
class TagFixTuning {
  const TagFixTuning({this.rareLanguageSongLimit = 30});

  factory TagFixTuning._read(_Reader r) {
    const d = TagFixTuning();
    return TagFixTuning(
      rareLanguageSongLimit: r.integer(
        'rareLanguageSongLimit',
        d.rareLanguageSongLimit,
        min: 1,
        max: 100000,
      ),
    );
  }

  /// "Fix similar songs too?" is offered for a wrong language only when the AI guessed that
  /// language for fewer songs than this (spec §6.9: wrong tags cluster in rare languages).
  final int rareLanguageSongLimit;
}
