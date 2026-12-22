import 'package:flutter/foundation.dart';
import 'package:music_player/data/logic/labels.dart' show isSameStyle;

import 'tag_fix.dart';

/// What the "similar songs" rule needs to know about one analysed song.
@immutable
class SimilarSongFacts {
  const SimilarSongFacts({
    required this.songId,
    required this.mixIndex,
    required this.folder,
    required this.aiTopStyle,
    required this.aiLanguageCode,
    required this.aiLanguageProbability,
    required this.isSungAfterFixes,
    required this.hasStyleFix,
    required this.hasLanguageFix,
  });

  final int songId;

  /// The sound mix the song is in; null when it is in none.
  final int? mixIndex;

  /// Relative path of the song's folder.
  final String folder;

  /// The AI's first style guess.
  final String? aiTopStyle;

  /// The AI's raw language guess, however unsure.
  final String? aiLanguageCode;
  final double? aiLanguageProbability;
  final bool isSungAfterFixes;
  final bool hasStyleFix;
  final bool hasLanguageFix;
}

/// Songs that probably carry the same wrong tag as [fixed] after the user
/// made [choice] (spec §6.9), in [all] order. Empty when the choice does not
/// remove a tag, or the song is in no sound mix. A wrong language is only
/// spread when the AI guessed it for fewer than [rareLanguageSongLimit] songs
/// (`tagFixes.rareLanguageSongLimit` in `assets/config/tuning.json`).
List<int> similarSongCandidates(
  SimilarSongFacts fixed,
  TagChoice choice,
  List<SimilarSongFacts> all, {
  required int rareLanguageSongLimit,
}) {
  final mix = fixed.mixIndex;
  if (mix == null || !removesTag(choice)) return const [];
  final sameMix = [
    for (final song in all)
      if (song.songId != fixed.songId && song.mixIndex == mix) song,
  ];
  switch (choice) {
    case LanguageChoice() || VoiceChoice():
      final language = fixed.aiLanguageCode;
      if (language == null) return const [];
      final guessedCount = all.where((s) => s.aiLanguageCode == language).length;
      if (guessedCount >= rareLanguageSongLimit) return const [];
      final onlySung = choice is VoiceChoice;
      return [
        for (final song in sameMix)
          if (song.aiLanguageCode == language &&
              !song.hasLanguageFix &&
              (!onlySung || song.isSungAfterFixes))
            song.songId,
      ];
    case StyleChoice():
      final style = fixed.aiTopStyle;
      if (style == null) return const [];
      return [
        for (final song in sameMix)
          if (song.aiTopStyle case final songStyle?
              when isSameStyle(songStyle, style) &&
                  song.folder == fixed.folder &&
                  !song.hasStyleFix)
            song.songId,
      ];
    case TempoChoice() || KeyChoice() || LongFileChoice():
      return const [];
  }
}
