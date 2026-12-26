import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/duration_format.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/balanced_lines.dart';
import '../../../core/widgets/sheet_message.dart';
import '../../../core/widgets/whole_words.dart';
import '../../../data/chords/progression_finder.dart' show SongStretch;
import '../../../data/chords/progression_marks.dart';
import '../now_playing_view_model.dart';
import 'progression_marks_painters.dart';

/// The whole song as a thin line with a mark for each place of a progression. A tap plays the song
/// from the start of the nearest place (design tonal-progjump.css `.pj-line`).
class ProgressionMarksLine extends ConsumerWidget {
  const ProgressionMarksLine({
    super.key,
    required this.songId,
    required this.places,
    required this.songLength,
    required this.playingIndex,
  });

  final int songId;

  /// Not empty.
  final List<SongStretch> places;
  final Duration songLength;

  /// The place that plays now, or null.
  final int? playingIndex;

  /// `.pj-ends { margin-top: -4px }`, and the 2 that a finger's height adds below the line.
  static const double _endsOverlap = 6;
  static const double _endsGap = AppSpacing.sm;

  Future<void> _playFrom(BuildContext context, WidgetRef ref, Duration start) async {
    final title = ref.read(songRowProvider(songId)).value?.title;
    final startsSong = await ref.read(nowPlayingActionsProvider).playFrom(songId, start);
    if (!startsSong || title == null || !context.mounted) return;
    showSnackBarOverSheet(
      context,
      message: AppLocalizations.of(
        context,
      ).progressionPlayingSong(title, formatSongDuration(start)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final isPlayingSong = ref.watch(nowPlayingSongIdProvider.select((id) => id == songId));
    final endStyle = AppChordsText.progressionLineEnds.copyWith(color: colors.onSurfaceVariant);
    final words = switch (playingIndex) {
      final index? => l10n.progressionPlayingFrom(formatSongDuration(places[index].start)),
      null when isPlayingSong => l10n.progressionPlaces(places.length),
      null => l10n.progressionPlacesOfSong(places.length),
    };
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSizes.minTouchTarget - _endsOverlap),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _endsGap,
            children: [
              Text(formatSongDuration(Duration.zero), style: endStyle),
              Expanded(
                child: Center(
                  child: WholeWords(
                    child: BalancedLines(
                      child: Text(
                        words,
                        textAlign: TextAlign.center,
                        style: AppChordsText.progressionLineWords.copyWith(color: colors.onSurface),
                      ),
                    ),
                  ),
                ),
              ),
              Text(formatSongDuration(songLength), style: endStyle),
            ],
          ),
        ),
        SizedBox(
          height: AppSizes.minTouchTarget,
          child: Semantics(
            container: true,
            explicitChildNodes: true,
            label: l10n.progressionPlacesSpoken(places.length),
            child: LayoutBuilder(
              builder: (context, constraints) => _Track(
                geometry: MarkGeometry(
                  places,
                  songLength: songLength,
                  width: constraints.maxWidth,
                  minMarkWidth: ProgressionMarksPainter.minMarkWidth,
                ),
                songLength: songLength,
                playingIndex: playingIndex,
                hasHead: isPlayingSong,
                labelOf: (index) {
                  final time = formatSongDuration(places[index].start);
                  return isPlayingSong
                      ? l10n.progressionPlayFrom(time)
                      : l10n.progressionPlaySongFrom(time);
                },
                onTap: (index) => _playFrom(context, ref, places[index].start),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The line, on it where the song is, and over both the marks, so that the song never covers a mark,
/// however short. It runs with the text direction, as the seek bar does.
class _Track extends StatelessWidget {
  const _Track({
    required this.geometry,
    required this.songLength,
    required this.playingIndex,
    required this.hasHead,
    required this.labelOf,
    required this.onTap,
  });

  final MarkGeometry geometry;
  final Duration songLength;
  final int? playingIndex;
  final bool hasHead;
  final String Function(int index) labelOf;
  final ValueChanged<int> onTap;

  /// More marks than this lie on each other: a very long mix. Then the screen reader gets one button
  /// for those in one spot, which plays the first of them. A finger still gets the nearest mark.
  static const int _mostSingleButtons = 200;

  bool _isPlayingIn(MarkGroup group) {
    final index = playingIndex;
    return index != null && index >= group.first && index <= group.last;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // The screen reader has the buttons below.
      excludeFromSemantics: true,
      onTapUp: (details) {
        final x = details.localPosition.dx;
        onTap(geometry.nearestTo(isRtl ? geometry.width - x : x));
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(painter: ProgressionRailPainter(color: colors.outline)),
          if (hasHead) _SongHead(songLength: songLength),
          RepaintBoundary(
            child: CustomPaint(
              painter: ProgressionMarksPainter(
                geometry: geometry,
                playingIndex: playingIndex,
                isRtl: isRtl,
                color: colors.primary,
              ),
            ),
          ),
          for (final group in geometry.groups(mostSingle: _mostSingleButtons))
            if (geometry.areaOfGroup(group) case (:final left, :final right))
              PositionedDirectional(
                start: left,
                width: right - left,
                top: 0,
                bottom: 0,
                child: Semantics(
                  container: true,
                  button: true,
                  selected: _isPlayingIn(group),
                  label: labelOf(group.first),
                  onTap: () => onTap(group.first),
                ),
              ),
        ],
      ),
    );
  }
}

/// Where the song is now. A new position repaints this line alone and builds nothing.
class _SongHead extends ConsumerStatefulWidget {
  const _SongHead({required this.songLength});

  final Duration songLength;

  @override
  ConsumerState<_SongHead> createState() => _SongHeadState();
}

class _SongHeadState extends ConsumerState<_SongHead> {
  final ValueNotifier<int> _positionMs = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      nowPlayingPlayerStateProvider.select((state) => state.value?.positionMs ?? 0),
      (_, positionMs) => _positionMs.value = positionMs,
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _positionMs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: ProgressionHeadPainter(
        positionMs: _positionMs,
        lengthMs: widget.songLength.inMilliseconds,
        isRtl: Directionality.of(context) == TextDirection.rtl,
        color: context.colors.onSurface,
        edgeColor: context.colors.surfaceContainerHigh,
      ),
    ),
  );
}
