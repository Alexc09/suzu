import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/balanced_lines.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../../data/chords/progression_finder.dart';
import '../../../data/chords/progression_numbers.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../platform/models.dart' show ChordModel;
import '../../../shared/progressions/yours_badge.dart';
import '../now_playing_view_model.dart';
import 'all_progressions_link.dart';
import 'chord_analysis_controller.dart' show ChordJob;
import 'chord_name_text.dart';
import 'chords_view_model.dart';
import 'progression_marks_line.dart';
import 'shown_chords.dart';
import 'song_detection.dart';
import 'song_progressions.dart';
import 'spoken_chord.dart';

part 'chord_progression_card.dart';

/// Where the progression of a song shows (design tonal-progs.css `.pg-body`, `.pg-card`).
enum ProgressionPlace {
  /// The sheet "Chord progression".
  sheet(loopSide: AppSpacing.lg, textSide: AppSpacing.xl),

  /// The card in Song info, which has its own padding.
  songInfo(loopSide: 0, textSide: 0);

  const ProgressionPlace({required this.loopSide, required this.textSide});

  final double loopSide;
  final double textSide;

  TextStyle get numbers => switch (this) {
    sheet => AppChordsText.progressionNumbers,
    songInfo => AppChordsText.progressionCardNumbers,
  };
}

/// What the sentences about the numbers of some progressions name. [songKey]: the song's own key, when
/// they count from another one. [unsureKey]: the song's key, when their chords don't fit it.
typedef _KeyWords = ({ChordKey key, ChordKey? songKey, ChordKey? unsureKey});

/// The chords that repeat in a song, by number, by name and by chord, or why there are none to show.
/// Empty until that is known.
class ChordProgressionContent extends ConsumerWidget {
  const ChordProgressionContent({
    super.key,
    required this.songId,
    required this.place,
    this.onOpenChords,
  });

  final int songId;
  final ProgressionPlace place;

  /// "Open Chords", under a song whose chords are not analysed yet. Null: no button.
  final VoidCallback? onOpenChords;

  static const EdgeInsets _openChordsMargin = EdgeInsets.only(bottom: AppSpacing.sm);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: switch (ref.watch(chordsViewProvider(songId))) {
        null => const [],
        ChordsReady() || NoChordsDetected() => _repeating(context, ref),
        ChordsNotAnalysed() || ChordsAnalysing() || ChordsFailed() => [
          _text(context, l10n.chordProgressionNotAnalysed, isQuiet: true),
          if (onOpenChords case final open?)
            Padding(
              padding: _openChordsMargin.add(EdgeInsets.symmetric(horizontal: place.textSide)),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: PillButton(
                  label: l10n.chordProgressionOpenChords,
                  icon: AppIcons.musicNote,
                  style: PillButtonStyle.tonal,
                  isSmall: true,
                  onPressed: open,
                ),
              ),
            ),
        ],
      },
    );
  }

  /// In the order heard, together with what their numbers mean. Both models' chords can count from
  /// different keys: then each has its own cards and sentence.
  List<Widget> _repeating(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final detection = ref.watch(songDetectionProvider(songId));
    if (detection == null) return const [];
    final (:progressions, :isOutsideKey) = detection;
    if (progressions.isEmpty) return [_text(context, l10n.chordProgressionNone)];
    final jobs = {for (final detected in progressions) detected.job};
    final cards = <_KeyWords, List<Widget>>{};
    for (final detected in _inOrderHeard(progressions)) {
      final job = detected.job;
      final stepNumbers = ref.watch(songStepNumbersProvider(job));
      final view = ref.watch(chordTimelineProvider(job));
      if (stepNumbers == null || view is! ChordsReady) return const [];
      final chords = ShownChords(
        timeline: view.timeline,
        settings: ref.watch(chordsSettingsProvider),
        pitchSemitones: ref.watch(speedPitchProvider.select((v) => v.pitchHeard.round())),
      );
      final words = _keyWordsOf(stepNumbers, chords, [
        for (final other in progressions)
          if (other.job == job) other.progression,
      ], isOutsideKey: isOutsideKey);
      (cards[words] ??= []).add(
        _card(
          context,
          ref,
          detected,
          stepNumbers,
          chords,
          words,
          isOnlyLoop: progressions.length == 1,
          isOutsideKey: isOutsideKey,
        ),
      );
    }
    return [
      if (!isOutsideKey && jobs.length == 1 && progressions.length > 1)
        _text(context, l10n.chordProgressionTwo),
      for (final MapEntry(key: words, value: cards) in cards.entries) ...[
        if (words.unsureKey case final key?)
          _keyText(context, key, (key, _) => l10n.chordProgressionKeyUnsure(key)),
        ...cards,
        _keyText(context, words.key, l10n.chordProgressionText, isQuiet: true, isAfterLoop: true),
        if (words.songKey case final songKey?)
          _keyText(
            context,
            songKey,
            (key, _) => l10n.chordProgressionOtherKey(key),
            isQuiet: true,
            isAfterLoop: true,
          ),
      ],
      if (!isOutsideKey && place == ProgressionPlace.sheet) const AllProgressionsLink(),
    ];
  }

  /// The key may be wrong when the loops don't fit it, and so may the numbers. Not when they count from
  /// a key that the user corrected and that all the chords fit.
  static _KeyWords _keyWordsOf(
    SongStepNumbers stepNumbers,
    ShownChords chords,
    List<FoundProgression> progressions, {
    required bool isOutsideKey,
  }) {
    // All progressions of the same chords count from the same key.
    final first = progressions.first;
    final fitsKey =
        !isOutsideKey || progressions.expand((loop) => loop.steps).every(stepNumbers.isInKey);
    final songKey = chords.held(stepNumbers.key);
    return (
      key: chords.held(stepNumbers.keyOf(first)),
      songKey: stepNumbers.countsFromOtherKey(first) ? songKey : null,
      unsureKey: fitsKey ? null : songKey,
    );
  }

  Widget _card(
    BuildContext context,
    WidgetRef ref,
    DetectedProgression detected,
    SongStepNumbers stepNumbers,
    ShownChords chords,
    _KeyWords words, {
    required bool isOnlyLoop,
    required bool isOutsideKey,
  }) {
    final l10n = AppLocalizations.of(context);
    final (:progression, :job, :isOnlyThere) = detected;
    final all = ref.watch(allProgressionsProvider);
    final otherKey = words.songKey == null ? null : words.key;
    return _LoopCard(
      job: job,
      progression: progression,
      isOnlyLoop: isOnlyLoop,
      place: place,
      numbers: _Numbers(
        stepNumbers.numbersOf(progression),
        spoken: progression.spoken(l10n, stepNumbers, all, otherKey: otherKey),
        style: place.numbers,
      ),
      name: _LoopName(
        progression.nameIn(l10n, all),
        isOwn: progression.isOwnIn(all),
        isOnlyThisSongs: !isOutsideKey && progression.isOnlyThisSongsIn(all),
        otherKey: otherKey,
      ),
      detectedWith: isOnlyThere ? job.model : null,
      chords: chords.namesOfProgression(progression.steps, key: words.key),
    );
  }

  static List<DetectedProgression> _inOrderHeard(List<DetectedProgression> progressions) =>
      [...progressions]..sort(
        (a, b) =>
            a.progression.stretches.first.start.compareTo(b.progression.stretches.first.start),
      );

  Widget _text(BuildContext context, String text, {bool isQuiet = false}) => _line(
    _SpokenText(
      spoken: text,
      style: _textStyle(context, isQuiet: isQuiet),
      spans: [TextSpan(text: text)],
    ),
  );

  /// A sentence that names [key] and its first note.
  Widget _keyText(
    BuildContext context,
    ChordKey key,
    String Function(String key, String note) text, {
    bool isQuiet = false,
    bool isAfterLoop = false,
  }) {
    final l10n = AppLocalizations.of(context);
    return _line(
      _TextWithNote(
        text: (note) => text(l10n.tagFixKeyValue(note, key.isMinor ? 'minor' : 'major'), note),
        note: key.noteName(key.root!),
        style: _textStyle(context, isQuiet: isQuiet),
      ),
      isAfterLoop: isAfterLoop,
    );
  }

  /// `.pg-say`, and `.pg-say.pg-on` when not [isQuiet].
  static TextStyle _textStyle(BuildContext context, {required bool isQuiet}) => isQuiet
      ? _scaled(context, context.appText.note, context.colors.onSurfaceVariant)
      : _scaled(context, AppChordsText.progressionChords, context.colors.onSurface);

  /// `.pg-say { margin: 4px 24px 10px }`. The margin of a loop above it takes in the 4.
  Widget _line(Widget text, {bool isAfterLoop = false}) => Padding(
    padding: EdgeInsets.fromLTRB(
      place.textSide,
      isAfterLoop ? 0 : AppSpacing.xs,
      place.textSide,
      10,
    ),
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: BalancedLines(child: text),
    ),
  );
}
