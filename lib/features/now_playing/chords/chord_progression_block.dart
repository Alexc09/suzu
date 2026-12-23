import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/chords/chord_names.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/known_progressions.dart';
import '../../../data/chords/progression_finder.dart';
import '../../../data/chords/progression_numbers.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../shared/song_lists/filter_parts.dart' show SheetGroupLabel;
import 'chord_name_text.dart';
import 'chords_view_model.dart';
import 'shown_chords.dart';
import 'song_progressions.dart';
import 'spoken_chord.dart';

/// In the sheet "Chords of this song": the chords that repeat in it, by number and by name, or that
/// there are none to show (design `tonal-progressions.css`). Nothing while the song has no chords.
class ChordProgressionBlock extends ConsumerWidget {
  const ChordProgressionBlock({super.key, required this.songId});

  final int songId;

  /// `.sgroup` and `.ch-prog`: 16 from the sheet's side, and 16 more to the text.
  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    AppSpacing.lg * 2,
    AppSpacing.xs,
    AppSpacing.lg * 2,
    AppSpacing.md + AppSpacing.lg,
  );

  /// Above each progression and the line under them.
  static const double _gap = 10;
  static const double _noneGap = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progressions = ref.watch(songProgressionsProvider(songId));
    final view = ref.watch(chordsViewProvider(songId));
    final stepNumbers = ref.watch(songStepNumbersProvider(songId));
    if (progressions == null || view is! ChordsReady) return const SizedBox.shrink();
    if (progressions.isNotEmpty && stepNumbers == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final chords = ShownChords(
      timeline: view.timeline,
      settings: ref.watch(chordsSettingsProvider),
      pitchSemitones: ref.watch(speedPitchProvider.select((v) => v.pitchHeard.round())),
    );
    final inOrderHeard = [...progressions]
      ..sort((a, b) => a.stretches.first.start.compareTo(b.stretches.first.start));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetGroupLabel(l10n.chordProgression),
        Padding(
          padding: _padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (inOrderHeard.isEmpty || stepNumbers == null)
                Padding(
                  padding: const EdgeInsets.only(top: _noneGap),
                  child: _NoneNote(songId: songId, songKey: chords.key),
                )
              else ...[
                for (final progression in inOrderHeard) ...[
                  const SizedBox(height: _gap),
                  _NumbersAndName(progression, stepNumbers),
                  _ChordRow(chords: chords, steps: progression.steps),
                ],
                const SizedBox(height: _gap),
                _StepsNote(firstNote: chords.noteName(stepNumbers.firstNote)),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// "1-6-2-5 Turnaround", or only the numbers.
class _NumbersAndName extends StatelessWidget {
  const _NumbersAndName(this.progression, this.stepNumbers);

  final FoundProgression progression;
  final SongStepNumbers stepNumbers;

  /// `.ch-prog-n i { padding: 0 1px }`.
  static const WidgetSpan _besideDash = WidgetSpan(child: SizedBox(width: 1));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final numbers = _scaled(context, AppChordsText.progressionNumbers, colors.onSurface);
    final dash = TextSpan(
      text: '-',
      style: TextStyle(color: colors.onSurfaceVariant, fontWeight: AppChordsText.progressionDash),
    );
    return _SpokenText(
      spoken: progression.spoken(l10n, stepNumbers),
      style: numbers,
      spans: [
        for (final (index, step) in progression.steps.indexed) ...[
          if (index > 0) ...[_besideDash, dash, _besideDash],
          ...chordTextSpans(
            stepNumbers.numberOf(step),
            size: numbers.fontSize!,
            color: colors.onSurface,
          ),
        ],
        if (progression.nameIn(l10n) case final name?) ...[
          const WidgetSpan(child: SizedBox(width: AppSpacing.md)),
          TextSpan(
            text: name,
            style: _scaled(context, AppChordsText.progressionName, colors.onSurface),
          ),
        ],
      ],
    );
  }
}

/// "C – Am – Dm – G".
class _ChordRow extends StatelessWidget {
  const _ChordRow({required this.chords, required this.steps});

  final ShownChords chords;
  final List<ProgressionStep> steps;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = chords.namesOfProgression(steps);
    final style = _scaled(
      context,
      AppChordsText.progressionChords,
      context.colors.onSurfaceVariant,
    );
    return _SpokenText(
      spoken: [for (final name in names) spokenChord(l10n, name)].join(', '),
      style: style,
      spans: [
        for (final (index, name) in names.indexed) ...[
          if (index > 0) const TextSpan(text: ' – '),
          _wholeName(name.root + name.rest, style),
        ],
      ],
    );
  }
}

/// "No repeating chords detected in this song.", or that the ones that repeat don't fit the key.
class _NoneNote extends ConsumerWidget {
  const _NoneNote({required this.songId, required this.songKey});

  final int songId;

  /// As the names on the screen are written: moved with Pitch and the capo.
  final ChordKey songKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final root = songKey.root;
    final style = _scaled(context, AppChordsText.progressionChords, context.colors.onSurface);
    if (root == null || !ref.watch(repeatsOnlyOutsideKeyProvider(songId))) {
      return Text(l10n.chordProgressionNone, style: style, textScaler: TextScaler.noScaling);
    }
    // This is the key found with the chords, which decides what fits. A key the user corrected in Song
    // info only changes how the steps are numbered.
    return _TextWithNote(
      text: (note) => l10n.chordProgressionOutsideKey(
        l10n.tagFixKeyValue(note, songKey.isMinor ? 'minor' : 'major'),
      ),
      note: songKey.noteName(root),
      style: style,
    );
  }
}

/// "These chords repeat in this song. …, and 1 is D♭."
class _StepsNote extends StatelessWidget {
  const _StepsNote({required this.firstNote});

  final String firstNote;

  @override
  Widget build(BuildContext context) => _TextWithNote(
    text: AppLocalizations.of(context).chordProgressionText,
    note: firstNote,
    style: _scaled(context, context.appText.note, context.colors.onSurfaceVariant),
  );
}

/// A sentence with a note in it, whose sign is drawn. [style] is [_scaled].
class _TextWithNote extends StatelessWidget {
  const _TextWithNote({required this.text, required this.note, required this.style});

  final String Function(String note) text;
  final String note;
  final TextStyle style;

  /// Stands for the note, to see where the translation has it.
  static const String _notePlace = '\uFFFC';

  @override
  Widget build(BuildContext context) => _SpokenText(
    spoken: text(spokenNote(AppLocalizations.of(context), note)),
    style: style,
    spans: [
      for (final (index, part) in text(_notePlace).split(_notePlace).indexed) ...[
        if (index > 0) _wholeName(note, style),
        TextSpan(text: part),
      ],
    ],
  );
}

/// [style] at the user's text size: signs that are drawn do not grow by themselves.
TextStyle _scaled(BuildContext context, TextStyle style, Color color) =>
    style.copyWith(fontSize: MediaQuery.textScalerOf(context).scale(style.fontSize!), color: color);

/// "D♭maj7", which no line end cuts in two.
WidgetSpan _wholeName(String name, TextStyle style) => WidgetSpan(
  alignment: PlaceholderAlignment.baseline,
  baseline: TextBaseline.alphabetic,
  child: Text.rich(
    TextSpan(
      children: chordTextSpans(name, size: style.fontSize!, color: style.color!),
    ),
    style: style,
    textScaler: TextScaler.noScaling,
  ),
);

/// Text with drawn signs, in a [_scaled] style, and what the screen reader says for it.
class _SpokenText extends StatelessWidget {
  const _SpokenText({required this.spoken, required this.style, required this.spans});

  final String spoken;
  final TextStyle style;
  final List<InlineSpan> spans;

  @override
  Widget build(BuildContext context) => Semantics(
    label: spoken,
    excludeSemantics: true,
    child: Text.rich(
      TextSpan(children: spans),
      style: style,
      textScaler: TextScaler.noScaling,
    ),
  );
}
