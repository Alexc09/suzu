import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/analysis_indicator.dart';
import '../../../core/widgets/chords_icon.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../data/chords/chords_settings.dart';
import '../../../data/playback/speed_pitch_controller.dart';
import '../../../platform/models.dart' show ChordModel;
import 'big_chord_view.dart';
import 'chord_cards_view.dart';
import 'chord_colors.dart';
import 'chord_table_view.dart';
import 'chords_frame.dart';
import 'chords_view_model.dart';
import 'keep_screen_on.dart';
import 'paused_chord_speech.dart';
import 'playing_chord.dart';
import 'shown_chords.dart';
import 'song_chord_choice.dart';
import 'song_follower.dart';

/// The middle of Now playing with the chords: the style the user picked, or why there are none.
class ChordsPane extends ConsumerWidget {
  const ChordsPane({super.key, required this.songId});

  final int songId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(songChordActionsProvider);
    void analyse() => actions.analyse(songId);
    PillButton? useFastInstead(ChordModel model, {bool canUseFast = true}) =>
        model == ChordModel.fast || !canUseFast
        ? null
        : PillButton(
            label: l10n.chordsUseFast,
            style: PillButtonStyle.tonal,
            onPressed: () => actions.pick(songId, ChordModel.fast),
          );
    ref.listen(songChordChoiceProvider(songId), (before, now) {
      final isDetailedDone =
          before?.shown == ChordModel.fast &&
          before!.detailed.stage.isActive &&
          now?.detailed.stage == ChordWorkStage.ready;
      // Not under another page.
      if (!isDetailedDone || !TickerMode.valuesOf(context).enabled) return;
      // Fast picked for the song: its chords stay, and "Show" picks Detailed.
      final isFastKept = now!.shown == ChordModel.fast;
      showAppSnackBar(
        context,
        message: l10n.chordsDetailedReady,
        actionLabel: isFastKept ? l10n.chordsShowDetailed : null,
        onUndo: isFastKept ? () => actions.pick(songId, ChordModel.detailed) : null,
      );
    });
    return KeepScreenOn(
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: l10n.chordsTitle,
        child: switch (ref.watch(chordsViewProvider(songId))) {
          null => const SizedBox.expand(),
          ChordsReady(:final timeline) => SongFollowerScope(
            key: ValueKey(songId),
            timeline: timeline,
            builder: (context, song) => PlayingChordTeller(
              songId: songId,
              timeline: timeline,
              song: song,
              child: _Style(
                chords: ShownChords(
                  timeline: timeline,
                  settings: ref.watch(chordsSettingsProvider),
                  // A record pitch (−2.81) is heard as the nearest key.
                  pitchSemitones: ref.watch(speedPitchProvider.select((v) => v.pitchHeard.round())),
                ),
                song: song,
              ),
            ),
          ),
          ChordsAnalysing(:final progress, :final model, :final isWaiting, :final canUseFast) =>
            _Message(
              icon: const ChordsIcon(),
              title: isWaiting
                  ? l10n.chordsWaitingForSong
                  : model == ChordModel.detailed
                  ? l10n.chordsAnalysingDetailed
                  : l10n.chordsAnalysingFast,
              progress: progress,
              timeLeft: isWaiting
                  ? null
                  : chordTimeLeft(
                      l10n,
                      model,
                      ref.watch(chordTimeLeftProvider((songId: songId, model: model))),
                    ),
              text: model == ChordModel.detailed
                  ? l10n.chordsAnalysingDetailedText
                  : l10n.chordsAnalysingText,
              buttons: [
                ?useFastInstead(model, canUseFast: canUseFast),
                PillButton(
                  label: l10n.chordsStop,
                  style: PillButtonStyle.outline,
                  onPressed: () => actions.stop(songId),
                ),
              ],
            ),
          ChordsNotAnalysed(:final stopped) => _Message(
            icon: const ChordsIcon(),
            title: l10n.chordsNotAnalysed,
            buttons: [
              PillButton(label: l10n.chordsAnalyse, onPressed: analyse),
              ?useFastInstead(stopped ?? ChordModel.fast),
            ],
          ),
          NoChordsDetected() => _Message(
            icon: const Icon(AppIcons.musicOff),
            title: l10n.chordsNone,
            text: l10n.chordsNoneText,
          ),
          ChordsFailed(:final model, :final canUseFast) => _Message(
            icon: const ChordsIcon(),
            title: l10n.chordsFailed,
            buttons: [
              PillButton(
                label: l10n.lyricsTryAgain,
                onPressed: () => actions.analyse(songId, model),
              ),
              ?useFastInstead(model, canUseFast: canUseFast),
            ],
          ),
        },
      ),
    );
  }
}

/// "About 12 min left". Null for Fast chords that are there in a moment.
String? chordTimeLeft(AppLocalizations l10n, ChordModel model, Duration? left) {
  final minutes = left?.inMinutes;
  if (model == ChordModel.fast && (minutes ?? 0) == 0) return null;
  // Over an hour in steps of 5 minutes: it is an estimate.
  final shown = minutes == null || minutes < 60 ? minutes : (minutes / 5).round() * 5;
  return analysisTimeLeft(l10n, shown);
}

/// The one place that decides which widget shows the chords. Every style gets the same two things:
/// what to show ([ShownChords]) and where the song is ([SongFollower]).
class _Style extends StatelessWidget {
  const _Style({required this.chords, required this.song});

  final ShownChords chords;
  final SongFollower song;

  @override
  Widget build(BuildContext context) =>
      PausedChordSpeech(chords: chords, song: song, child: _view());

  Widget _view() {
    final settings = chords.settings;
    if (settings.isOverview) {
      return switch (settings.overview) {
        ChordOverview.table => ChordTableView(chords: chords, song: song),
        ChordOverview.bigLetters => BigChordView(chords: chords, song: song),
      };
    }
    return switch (settings.style) {
      ChordStyle.bigChord => BigChordView(chords: chords, song: song),
      ChordStyle.cards => ChordCardsView(chords: chords, song: song),
      ChordStyle.table => ChordTableView(chords: chords, song: song),
    };
  }
}

/// An icon, a title and what to do, in the middle (design `.lyr-none`, as "No lyrics").
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    this.progress,
    this.timeLeft,
    this.text,
    this.buttons = const [],
  });

  final Widget icon;
  final String title;

  /// 0 to 1.
  final double? progress;

  /// Under the bar.
  final String? timeLeft;
  final String? text;
  final List<Widget> buttons;

  static const double _iconSize = 40;
  static const double _maxWidth = 340;
  static const double _wideMaxWidth = 520;
  static const double _textMaxWidth = 240;
  static const double _side = 32;
  static const double _gap = 10;
  static const double _progressWidth = 200;
  static const double _progressHeight = 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Landscape is low: the button must be in sight.
    final isWide = progress != null && ChordsRoom.isLandscape(context);
    return NotificationListener<ScrollNotification>(
      onNotification: (_) => true,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: _side, vertical: AppSpacing.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: isWide ? _wideMaxWidth : _maxWidth),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isWide) ...[
                  IconTheme.merge(
                    data: IconThemeData(size: _iconSize, color: colors.primary),
                    child: icon,
                  ),
                  const SizedBox(height: _gap),
                ],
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
                      semanticsLabel: title,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  if (timeLeft case final timeLeft?)
                    Text(
                      timeLeft,
                      textAlign: TextAlign.center,
                      style: AppLyricsText.note.copyWith(color: colors.onSurfaceVariant),
                    ),
                ],
                if (text case final text?) ...[
                  const SizedBox(height: _gap),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: isWide
                          ? _wideMaxWidth
                          : MediaQuery.textScalerOf(context).scale(_textMaxWidth),
                    ),
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: AppLyricsText.note.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ),
                ],
                if (buttons.isNotEmpty) const SizedBox(height: AppSpacing.lg),
                if (isWide)
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: _gap,
                    runSpacing: _gap,
                    children: buttons,
                  )
                else
                  for (final button in buttons) ...[
                    if (button != buttons.first) const SizedBox(height: _gap),
                    button,
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
