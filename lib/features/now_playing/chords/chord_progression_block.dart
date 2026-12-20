import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/chords/known_progressions.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import 'chords_view_model.dart';
import 'shown_chords.dart';
import 'song_progressions.dart';
import 'spoken_chord.dart';

/// In the sheet "Chords of this song": the chords that repeat in it, by number and by name, or that
/// there are none. Nothing while the song has no chords.
class ChordProgressionBlock extends ConsumerWidget {
  const ChordProgressionBlock({super.key, required this.songId});

  final int songId;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(
    AppSpacing.xl,
    AppSpacing.sm,
    AppSpacing.xl,
    AppSpacing.lg,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(songProgressionsProvider(songId));
    final view = ref.watch(chordsViewProvider(songId));
    if (found == null || view is! ChordsReady) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final chords = ShownChords(
      timeline: view.timeline,
      settings: ref.watch(chordsSettingsProvider),
      pitchSemitones: ref.watch(speedPitchProvider.select((v) => v.pitchHeard.round())),
    );
    final large = context.appText.rowTitle.copyWith(color: colors.onSurface);
    final small = Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant);
    return Padding(
      padding: _padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          Semantics(header: true, child: Text(l10n.chordProgression, style: small)),
          for (final progression in found) ...[
            Text(progression.line(l10n), semanticsLabel: progression.spoken(l10n), style: large),
            _ChordRow(chords: chords, steps: progression.steps, style: large),
          ],
          Text(
            found.isEmpty
                ? l10n.chordProgressionNone
                : l10n.chordProgressionText(chords.firstNoteName ?? ''),
            style: small,
          ),
        ],
      ),
    );
  }
}

/// "C – Am – Dm – G".
class _ChordRow extends StatelessWidget {
  const _ChordRow({required this.chords, required this.steps, required this.style});

  final ShownChords chords;
  final List<ProgressionStep> steps;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = chords.namesOfProgression(steps);
    return Text(
      [for (final name in names) '${name.root}${name.rest}'].join(' – '),
      semanticsLabel: [for (final name in names) spokenChord(l10n, name)].join(', '),
      style: style,
    );
  }
}
