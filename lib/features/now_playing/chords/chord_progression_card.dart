part of 'chord_progression_content.dart';

/// One loop: its numbers and name, its chords, and the line with its places in the
/// song. The one that plays has a ring and "Playing now", unless it is the only loop:
/// "Playing from 0:00" under the line says it all. The screen reader reads all above the line as one.
class _LoopCard extends ConsumerWidget {
  const _LoopCard({
    required this.job,
    required this.progression,
    required this.isOnlyLoop,
    required this.place,
    required this.chords,
    required this.numbers,
    required this.name,
    required this.detectedWith,
  });

  /// The chords it was detected in.
  final ChordJob job;
  final FoundProgression progression;
  final bool isOnlyLoop;
  final ProgressionPlace place;
  final Widget numbers;
  final Widget name;

  /// The song's other chords don't have it; null: they do, or there are none.
  final ChordModel? detectedWith;
  final List<ChordName> chords;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(16, 12, 16, 14);
  static const double _ringWidth = 2;
  static const double _playingGap = 10;

  /// `.pj-line { margin-top: 6px }`, less the 2 that a finger's height adds above the line.
  static const double _lineTopGap = AppSpacing.xs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final marks = ref.watch(progressionMarksProvider(job));
    final places = marks?.placesOf(progression) ?? const [];
    final playingIndex = ref.watch(
      playingPlaceProvider(
        job,
      ).select((playing) => identical(playing?.progression, progression) ? playing!.index : null),
    );
    final isPlayingSong = ref.watch(nowPlayingSongIdProvider.select((id) => id == job.songId));
    final canSayPlaying = isPlayingSong && !isOnlyLoop;
    final saysPlaying = canSayPlaying && playingIndex != null;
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
                        numbers,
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
                    name,
                    if (detectedWith case final model?) _DetectedWith(model),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.xs),
                      child: _ChordBoxes(chords),
                    ),
                  ],
                ),
              ),
              if (marks != null && places.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: _lineTopGap),
                  child: ProgressionMarksLine(
                    songId: job.songId,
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

/// "Turnaround", "Rainy day loop" with "Yours", "No name", or that no list has the loop.
class _LoopName extends StatelessWidget {
  const _LoopName(
    this.name, {
    required this.isOwn,
    required this.isOnlyThisSongs,
    required this.otherKey,
  });

  final String? name;
  final bool isOwn;
  final bool isOnlyThisSongs;

  /// The key that the numbers count from when it is not the song's: "Turnaround (in F major)".
  final ChordKey? otherKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final name = this.name;
    if (name == null) {
      final l10n = AppLocalizations.of(context);
      return _withKey(
        context,
        isOnlyThisSongs ? l10n.chordProgressionOnlyThisSongs : l10n.chordProgressionNoName,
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

/// "Detected with Fast chords only".
class _DetectedWith extends StatelessWidget {
  const _DetectedWith(this.model);

  final ChordModel model;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Text(
      l10n.chordProgressionDetectedWith(switch (model) {
        ChordModel.fast => l10n.chordsModelFast,
        ChordModel.detailed => l10n.chordsModelDetailed,
      }),
      style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
    );
  }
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
