import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/balanced_lines.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/own_progressions_repository.dart' show allProgressionsProvider;
import '../../../data/chords/progression_finder.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../shared/progressions/yours_badge.dart';
import '../../../shared/song_lists/progression_pages.dart';
import '../now_playing_view_model.dart';
import 'chord_name_text.dart';
import 'chords_view_model.dart';
import 'progression_marks_line.dart';
import 'shown_chords.dart';
import 'song_progressions.dart';
import 'spoken_chord.dart';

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
        final ChordsReady view => _repeating(context, ref, view),
        NoChordsDetected() => [_text(context, l10n.chordProgressionNone)],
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

  List<Widget> _repeating(BuildContext context, WidgetRef ref, ChordsReady view) {
    final l10n = AppLocalizations.of(context);
    final chords = ShownChords(
      timeline: view.timeline,
      settings: ref.watch(chordsSettingsProvider),
      pitchSemitones: ref.watch(speedPitchProvider.select((v) => v.pitchHeard.round())),
    );
    final found = ref.watch(songProgressionsProvider(songId));
    if (found == null) return const [];
    final progressions = _inOrderHeard(found);
    if (progressions.isEmpty) return _noneOrOutsideKey(context, ref, chords);
    final stepNumbers = ref.watch(songStepNumbersProvider(songId));
    if (stepNumbers == null) return const [];
    final hasTwo = progressions.length > 1;
    // All of a song's progressions count from the same key.
    final key = chords.held(stepNumbers.keyOf(progressions.first));
    final otherKey = stepNumbers.countsFromOtherKey(progressions.first) ? key : null;
    final all = ref.watch(allProgressionsProvider);
    return [
      if (hasTwo) _text(context, l10n.chordProgressionTwo),
      for (final progression in progressions)
        _LoopCard(
          songId: songId,
          progression: progression,
          isOnlyLoop: !hasTwo,
          place: place,
          numbers: _Numbers(
            stepNumbers.numbersOf(progression),
            spoken: progression.spoken(l10n, stepNumbers, all, otherKey: otherKey),
            style: place.numbers,
          ),
          name: _LoopName(
            progression.nameIn(l10n, all),
            isOwn: progression.isOwnIn(all),
            otherKey: otherKey,
          ),
          chords: chords.namesOfProgression(progression.steps, key: key),
        ),
      _keyText(context, key, l10n.chordProgressionText, isQuiet: true, isAfterLoop: true),
      if (otherKey != null)
        _keyText(
          context,
          chords.held(stepNumbers.key),
          (songKey, _) => l10n.chordProgressionOtherKey(songKey),
          isQuiet: true,
          isAfterLoop: true,
        ),
      if (place == ProgressionPlace.sheet) const _AllProgressionsLink(),
    ];
  }

  /// This names the key found with the chords, which decides what fits. A key the user corrected in
  /// Song info only changes how the steps are numbered.
  List<Widget> _noneOrOutsideKey(BuildContext context, WidgetRef ref, ShownChords chords) {
    final l10n = AppLocalizations.of(context);
    final outsideKey = ref.watch(progressionsOutsideKeyProvider(songId));
    if (outsideKey == null) return const [];
    if (outsideKey.isEmpty) return [_text(context, l10n.chordProgressionNone)];
    return [
      _keyText(context, chords.key, (key, _) => l10n.chordProgressionOutsideKey(key)),
      for (final loop in _inOrderHeard(outsideKey))
        _LoopCard(
          songId: songId,
          progression: loop,
          isOnlyLoop: outsideKey.length == 1,
          place: place,
          chords: chords.namesOfProgression(loop.steps, key: chords.key),
        ),
    ];
  }

  static List<FoundProgression> _inOrderHeard(List<FoundProgression> progressions) =>
      [...progressions]..sort((a, b) => a.stretches.first.start.compareTo(b.stretches.first.start));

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

/// One loop: its numbers and name, when it has them, its chords, and the line with its places in the
/// song. The one that plays has a ring and "Playing now", unless it is the only loop:
/// "Playing from 0:00" under the line says it all. The screen reader reads all above the line as one.
class _LoopCard extends ConsumerWidget {
  const _LoopCard({
    required this.songId,
    required this.progression,
    required this.isOnlyLoop,
    required this.place,
    required this.chords,
    this.numbers,
    this.name,
  });

  final int songId;
  final FoundProgression progression;
  final bool isOnlyLoop;
  final ProgressionPlace place;
  final Widget? numbers;
  final Widget? name;
  final List<ChordName> chords;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(16, 12, 16, 14);
  static const double _ringWidth = 2;
  static const double _playingGap = 10;

  /// `.pj-line { margin-top: 6px }`, less the 2 that a finger's height adds above the line.
  static const double _lineTopGap = AppSpacing.xs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final marks = ref.watch(progressionMarksProvider(songId));
    final places = marks?.placesOf(progression) ?? const [];
    final playingIndex = ref.watch(
      playingPlaceProvider(
        songId,
      ).select((playing) => identical(playing?.progression, progression) ? playing!.index : null),
    );
    final isPlayingSong = ref.watch(nowPlayingSongIdProvider.select((id) => id == songId));
    final canSayPlaying = isPlayingSong && !isOnlyLoop;
    final saysPlaying = canSayPlaying && playingIndex != null;
    final chordBoxes = _ChordBoxes(chords);
    return Padding(
      padding: EdgeInsets.fromLTRB(place.loopSide, 0, place.loopSide, AppSpacing.sm),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surfaceContainerHigh,
          borderRadius: AppRadii.cardRadius,
          border: saysPlaying ? Border.all(color: colors.primary, width: _ringWidth) : null,
        ),
        child: Padding(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.xs,
            children: [
              MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.xs,
                  children: [
                    // Large text on a narrow phone: "Playing now" goes under the numbers. It has its
                    // room wherever it can come and go while the song plays, so that the marks never
                    // move under the finger that taps one.
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: _playingGap,
                      runSpacing: AppSpacing.xs,
                      children: [
                        numbers ?? chordBoxes,
                        if (canSayPlaying)
                          Visibility(
                            visible: saysPlaying,
                            maintainState: true,
                            maintainAnimation: true,
                            maintainSize: true,
                            child: const _PlayingNow(),
                          ),
                      ],
                    ),
                    ?name,
                    if (numbers != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xs),
                        child: chordBoxes,
                      ),
                  ],
                ),
              ),
              if (marks != null && places.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: _lineTopGap),
                  child: ProgressionMarksLine(
                    songId: songId,
                    places: places,
                    songLength: marks.songLength,
                    playingIndex: playingIndex,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "1-6-2-5".
class _Numbers extends StatelessWidget {
  const _Numbers(this.numbers, {required this.spoken, required this.style});

  final List<String> numbers;
  final String spoken;
  final TextStyle style;

  /// `.pg-n i { padding: 0 1px }`.
  static const WidgetSpan _besideDash = WidgetSpan(child: SizedBox(width: 1));

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = _scaled(context, this.style, colors.onSurface);
    final dash = TextSpan(
      text: '-',
      style: TextStyle(color: colors.onSurfaceVariant),
    );
    return _SpokenText(
      spoken: spoken,
      style: style,
      // Also in a language that is written from right to left.
      textDirection: TextDirection.ltr,
      spans: [
        for (final (index, number) in numbers.indexed) ...[
          if (index > 0) ...[_besideDash, dash, _besideDash],
          ...chordTextSpans(number, size: style.fontSize!, color: colors.onSurface),
        ],
      ],
    );
  }
}

/// "Turnaround", "Rainy day loop" with "Yours", or "No name".
class _LoopName extends StatelessWidget {
  const _LoopName(this.name, {required this.isOwn, required this.otherKey});

  final String? name;
  final bool isOwn;

  /// The key that the numbers count from when it is not the song's: "Turnaround (in F major)".
  final ChordKey? otherKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = this.name;
    if (name == null) {
      return _withKey(
        context,
        AppLocalizations.of(context).chordProgressionNoName,
        AppChordsText.progressionNoName.copyWith(color: colors.onSurfaceVariant),
      );
    }
    // The numbers above say the name too.
    final words = ExcludeSemantics(
      child: _withKey(
        context,
        name,
        AppChordsText.progressionName.copyWith(color: colors.onSurface),
        isKeyQuiet: true,
      ),
    );
    if (!isOwn) return words;
    // A long name takes its own lines, and the label goes under it.
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [words, const YoursBadge()],
    );
  }

  Widget _withKey(BuildContext context, String words, TextStyle style, {bool isKeyQuiet = false}) =>
      switch (otherKey) {
        null => Text(words, style: style),
        final key => _TextWithNote(
          text: (note) => withKey(AppLocalizations.of(context), words, key, note: note),
          note: key.noteName(key.root!),
          style: isKeyQuiet
              ? _scaled(context, AppChordsText.progressionKey, context.colors.onSurfaceVariant)
              : _scaled(context, style, style.color!),
          start: isKeyQuiet ? (words, _scaled(context, style, style.color!)) : null,
        ),
      };
}

/// "All chord progressions" (`.pg-all`).
class _AllProgressionsLink extends ConsumerWidget {
  const _AllProgressionsLink();

  /// The text starts where the sentences above do: 24.
  static const double _inset = AppSpacing.xs;
  static const EdgeInsetsDirectional _margin = EdgeInsetsDirectional.only(start: 20, end: 16);
  static const double _arrowSize = 20;
  static const double _arrowGap = 2;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: _margin,
    child: Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, AppSizes.minTouchTarget),
          padding: const EdgeInsets.symmetric(horizontal: _inset),
          textStyle: AppChordsText.progressionChords.copyWith(fontWeight: FontWeight.w600),
        ),
        onPressed: () => ref.read(progressionPagesProvider).openAll(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: _arrowGap,
          children: [
            Flexible(child: WholeWords(child: Text(AppLocalizations.of(context).progressionAll))),
            const Icon(AppIcons.chevronRight, size: _arrowSize),
          ],
        ),
      ),
    ),
  );
}

/// `.pg-now`.
class _PlayingNow extends StatelessWidget {
  const _PlayingNow();

  static const EdgeInsets _padding = EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 2);
  static const BorderRadius _corners = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: context.colors.primary, borderRadius: _corners),
    child: Padding(
      padding: _padding,
      child: Text(
        AppLocalizations.of(context).chordProgressionPlaying,
        style: AppChordsText.progressionPlaying.copyWith(color: context.colors.onPrimary),
      ),
    ),
  );
}

/// The chords of a loop, each in a small box and whole on one line.
class _ChordBoxes extends StatelessWidget {
  const _ChordBoxes(this.names);

  final List<ChordName> names;

  /// `.pg-chords > span`.
  static const double _minWidth = 36;
  static const double _minHeight = 28;
  static const double _gap = 6;
  static const BorderRadius _corners = BorderRadius.all(Radius.circular(6));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final style = _scaled(context, AppChordsText.progressionChords, colors.onSurface);
    return Semantics(
      label: [for (final name in names) spokenChord(l10n, name)].join(', '),
      excludeSemantics: true,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        child: Wrap(
          // As the numbers.
          textDirection: TextDirection.ltr,
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final name in names)
              Container(
                constraints: const BoxConstraints(minWidth: _minWidth, minHeight: _minHeight),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                decoration: BoxDecoration(
                  border: Border.all(color: colors.outline),
                  borderRadius: _corners,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: _wholeName(name.root + name.rest, style),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A sentence with a note in it, whose sign is drawn. [style] is [_scaled].
class _TextWithNote extends StatelessWidget {
  const _TextWithNote({required this.text, required this.note, required this.style, this.start});

  final String Function(String note) text;
  final String note;
  final TextStyle style;

  /// The words that [text] begins with in every language, with a style of their own.
  final (String, TextStyle)? start;

  /// Stands for the note, to see where the translation has it.
  static const String _notePlace = '\uFFFC';

  @override
  Widget build(BuildContext context) => _SpokenText(
    spoken: text(spokenNote(AppLocalizations.of(context), note)),
    style: style,
    spans: [
      for (final (index, part) in text(_notePlace).split(_notePlace).indexed) ...[
        if (index > 0)
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: _wholeName(note, style),
          ),
        if (start case (
          final words,
          final startStyle,
        ) when index == 0 && part.startsWith(words)) ...[
          TextSpan(text: words, style: startStyle),
          TextSpan(text: part.substring(words.length)),
        ] else
          TextSpan(text: part),
      ],
    ],
  );
}

/// [style] at the user's text size: signs that are drawn do not grow by themselves.
TextStyle _scaled(BuildContext context, TextStyle style, Color color) =>
    style.copyWith(fontSize: MediaQuery.textScalerOf(context).scale(style.fontSize!), color: color);

/// "D♭maj7" on one line. [style] is [_scaled].
Widget _wholeName(String name, TextStyle style) => Text.rich(
  TextSpan(
    children: chordTextSpans(name, size: style.fontSize!, color: style.color!),
  ),
  style: style,
  textDirection: TextDirection.ltr,
  maxLines: 1,
  softWrap: false,
  textScaler: TextScaler.noScaling,
);

/// Text with drawn signs, in a [_scaled] style, and what the screen reader says for it.
class _SpokenText extends StatelessWidget {
  const _SpokenText({
    required this.spoken,
    required this.style,
    required this.spans,
    this.textDirection,
  });

  final String spoken;
  final TextStyle style;
  final List<InlineSpan> spans;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) => Semantics(
    label: spoken,
    excludeSemantics: true,
    child: Text.rich(
      TextSpan(children: spans),
      style: style,
      textDirection: textDirection,
      textScaler: TextScaler.noScaling,
    ),
  );
}
