import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/l10n/word_in_sentence.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/whole_words.dart';
import '../../data/chords/known_progressions.dart';
import '../../data/chords/own_progression.dart';
import 'own_progression_editor_view_model.dart';

/// What the page says about the loop while it builds (prototype `.po-live`): what is missing, who has it
/// already, or how many songs repeat it.
class LoopCheckLine extends StatelessWidget {
  const LoopCheckLine({super.key, required this.draft, required this.waitMessage});

  final OwnProgressionDraft draft;

  /// Why the number of songs can still grow; null: it can't.
  final String? waitMessage;

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(24, 10, 24, 4);
  static const EdgeInsets _takenMargin = EdgeInsets.fromLTRB(16, 10, 16, 4);
  static const EdgeInsets _takenPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 10);
  static const BorderRadius _takenCorners = BorderRadius.all(Radius.circular(12));
  static const double _iconSize = 20;
  static const double _gap = 8;

  /// Room for as many lines from the start, so that the keys under it move less while the user taps.
  static const int _steadyLines = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = _textOf(AppLocalizations.of(context));
    final isTaken = draft.check is OwnLoopHasUsualName || draft.check is OwnLoopIsYoursAlready;
    final isReady = draft.check is OwnLoopIsFree && draft.hasName;
    final caution = context.appColors;
    final textColor = isTaken
        ? caution.onCautionContainer
        : isReady
        ? colors.onSurface
        : colors.onSurfaceVariant;
    final style = AppChordsText.progressionChords;
    final lineHeight = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    final line = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _gap,
      children: [
        Icon(
          isTaken
              ? AppIcons.info
              : isReady
              ? AppIcons.checkCircle
              : AppIcons.repeat,
          size: _iconSize,
          color: isReady ? colors.primary : textColor,
        ),
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: WholeWords(
              child: Text(text, style: style.copyWith(color: textColor)),
            ),
          ),
        ),
      ],
    );
    return isTaken
        ? Container(
            margin: _takenMargin,
            padding: _takenPadding,
            decoration: BoxDecoration(color: caution.cautionContainer, borderRadius: _takenCorners),
            child: line,
          )
        : Container(
            margin: _margin,
            constraints: BoxConstraints(minHeight: _steadyLines * lineHeight),
            child: line,
          );
  }

  String _textOf(AppLocalizations l10n) => switch (draft.check) {
    OwnLoopTooShort() when draft.steps.isEmpty => l10n.ownProgressionStart(
      fewestOwnSteps,
      mostOwnSteps,
    ),
    OwnLoopTooShort(:final missingSteps) => joinSentences(l10n, [
      l10n.ownProgressionMoreSteps(missingSteps, fewestOwnSteps, mostOwnSteps),
      if (draft.steps.length + missingSteps > fewestOwnSteps) l10n.ownProgressionRepeats,
    ]),
    OwnLoopHasUsualName(:final progression) => _knownText(l10n, progression),
    OwnLoopIsYoursAlready(:final progression) => l10n.ownProgressionYoursAlready(progression.name),
    OwnLoopIsFree() when !draft.hasName => l10n.ownProgressionNeedsName,
    OwnLoopIsFree() => _songsText(l10n),
  };

  static String _knownText(AppLocalizations l10n, KnownProgression progression) {
    final name = l10n.chordProgressionName(progression.name);
    // Songs with other chord lengths do not get the name.
    return progression.bars == null
        ? l10n.ownProgressionKnown(name)
        : l10n.ownProgressionKnownBars(name);
  }

  String _songsText(AppLocalizations l10n) => switch (draft.songs) {
    LoopSongsNotAsked() || LoopSongsCounting() => l10n.ownProgressionCounting,
    LoopSongsFailed() => l10n.ownProgressionReady,
    LoopSongsCounted(:final count) => switch (waitMessage) {
      null => l10n.ownProgressionSongs(count),
      final wait => joinSentences(l10n, [
        if (count == 0) l10n.ownProgressionReady else l10n.ownProgressionSongs(count),
        wait,
      ]),
    },
  };
}
