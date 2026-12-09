import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/chords_icon.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import 'big_chord_view.dart';
import 'chord_analysis_controller.dart';
import 'chord_cards_view.dart';
import 'chord_colors.dart';
import 'chord_table_view.dart';
import 'chords_view_model.dart';
import 'keep_screen_on.dart';
import 'shown_chords.dart';
import 'song_follower.dart';

/// The middle of Now playing with the chords: the style the user picked, or why there are none.
class ChordsPane extends ConsumerWidget {
  const ChordsPane({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void analyse() => ref
        .read(chordAnalysisProvider.notifier)
        .analyse(songId, ref.read(chordsSettingsProvider).model);
    return KeepScreenOn(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: l10n.chordsTitle,
        child: switch (ref.watch(chordsViewProvider(songId))) {
          null => const SizedBox.expand(),
          ChordsReady(:final timeline) => SongFollowerScope(
            key: ValueKey(timeline),
            timeline: timeline,
            builder: (context, song) => _Style(
              chords: ShownChords(
                timeline: timeline,
                settings: ref.watch(chordsSettingsProvider),
                pitchSemitones: ref.watch(speedPitchProvider.select((v) => v.pitchSemitones)),
              ),
              song: song,
            ),
          ),
          ChordsAnalysing(:final progress) => _Message(
            icon: const ChordsIcon(),
            title: l10n.chordsAnalysing,
            progress: progress,
            text: l10n.chordsAnalysingText,
          ),
          ChordsNotAnalysed() => _Message(
            icon: const ChordsIcon(),
            title: l10n.chordsNotAnalysed,
            button: PillButton(label: l10n.chordsAnalyse, onPressed: analyse),
          ),
          NoChordsDetected() => _Message(
            icon: const Icon(AppIcons.musicOff),
            title: l10n.chordsNone,
            text: l10n.chordsNoneText,
          ),
          ChordsFailed() => _Message(
            icon: const ChordsIcon(),
            title: l10n.chordsFailed,
            button: PillButton(label: l10n.lyricsTryAgain, onPressed: analyse),
          ),
        },
      ),
    );
  }
}

/// The one place that decides which widget shows the chords. Every style gets the same two things:
/// what to show ([ShownChords]) and where the song is ([SongFollower]).
class _Style extends StatelessWidget {
  const _Style({required this.chords, required this.song});

  final ShownChords chords;
  final SongFollower song;

  @override
  Widget build(BuildContext context) {
    final settings = chords.settings;
    if (settings.isOverview) {
      return switch (settings.overview) {
        ChordOverview.table => ChordTableView(chords: chords, song: song),
        ChordOverview.bigLetters => const _NotBuiltYet(),
      };
    }
    return switch (settings.style) {
      ChordStyle.bigChord => BigChordView(chords: chords, song: song),
      ChordStyle.cards => ChordCardsView(chords: chords, song: song),
      ChordStyle.table => ChordTableView(chords: chords, song: song),
    };
  }
}

class _NotBuiltYet extends StatelessWidget {
  const _NotBuiltYet();

  @override
  Widget build(BuildContext context) =>
      _Message(icon: const ChordsIcon(), title: AppLocalizations.of(context).chordsComingLater);
}

/// An icon, a title and what to do, in the middle (design `.lyr-none`, as "No lyrics").
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, this.progress, this.text, this.button});

  final Widget icon;
  final String title;

  /// 0 to 1.
  final double? progress;
  final String? text;
  final Widget? button;

  static const double _iconSize = 40;
  static const double _maxWidth = 340;
  static const double _textMaxWidth = 240;
  static const double _side = 32;
  static const double _gap = 10;
  static const double _progressWidth = 200;
  static const double _progressHeight = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    return NotificationListener<ScrollNotification>(
      onNotification: (_) => true,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: _side, vertical: AppSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconTheme.merge(
                  data: IconThemeData(size: _iconSize, color: colors.primary),
                  child: icon,
                ),
                const SizedBox(height: _gap),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppLyricsText.noneTitle.copyWith(color: colors.onSurface),
                  ),
                ),
                if (progress case final progress?) ...[
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: _progressWidth,
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: _progressHeight,
                      borderRadius: AppRadii.pillRadius,
                      backgroundColor: ChordColors.of(context).progressTrack,
                      color: colors.primary,
                      semanticsLabel: l10n.chordsAnalysing,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                ],
                if (text case final text?) ...[
                  const SizedBox(height: _gap),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.textScalerOf(context).scale(_textMaxWidth),
                    ),
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: AppLyricsText.note.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ],
                if (button case final button?) ...[const SizedBox(height: AppSpacing.lg), button],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
