import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_icons.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'pill_button.dart';
import 'undo_snackbar.dart';

/// The two states the song analysis indicator shows (design items 8–9). Home and the Styles
/// screens show nothing in any other state.
enum AnalysisIndicatorState { running, waitingForCharging }

/// "212 of 646 songs analysed", "Starting to analyse 646 songs" (none done yet) or
/// "Paused · waiting for charging".
String analysisHeadline(
  AppLocalizations l10n,
  AnalysisIndicatorState state, {
  required int analysedCount,
  required int songCount,
}) => switch (state) {
  AnalysisIndicatorState.running when analysedCount == 0 => l10n.analysisStarting(songCount),
  AnalysisIndicatorState.running => l10n.analysisRunning(analysedCount, songCount),
  AnalysisIndicatorState.waitingForCharging => l10n.analysisWaitingForCharging,
};

/// The line under the number of songs while analysing: "About 1 h 15 min left", "Less than a minute
/// left" (0) or "Working out the time left" (null). [minutesLeft] comes rounded from the analysis job.
String analysisTimeLeft(AppLocalizations l10n, int? minutesLeft) {
  if (minutesLeft == null) return l10n.analysisTimeLeftNotKnown;
  final hours = minutesLeft ~/ Duration.minutesPerHour;
  final minutes = minutesLeft % Duration.minutesPerHour;
  return switch ((hours, minutes)) {
    (0, 0) => l10n.analysisTimeLeftUnderAMinute,
    (0, _) => l10n.analysisTimeLeftMinutes(minutes),
    (_, 0) => l10n.analysisTimeLeftHours(hours),
    _ => l10n.analysisTimeLeftHoursMinutes(hours, minutes),
  };
}

/// Filled `auto_awesome` in `primary` while analysing; muted `battery_charging_full` while it
/// waits for charging.
class AnalysisStatusIcon extends StatelessWidget {
  const AnalysisStatusIcon({super.key, required this.state});

  final AnalysisIndicatorState state;

  static const double _size = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return switch (state) {
      AnalysisIndicatorState.running => Icon(
        AppIcons.autoAwesome,
        size: _size,
        fill: 1,
        color: colors.primary,
      ),
      AnalysisIndicatorState.waitingForCharging => Icon(
        AppIcons.batteryChargingFull,
        size: _size,
        color: colors.onSurfaceVariant,
      ),
    };
  }
}

/// The tonal small "Start now" button shown while analysis waits for charging. It calls
/// [onStartNow] and shows "Analysing now, without waiting for charging" with Undo, which calls
/// [onUndo].
class AnalysisStartNowButton extends StatelessWidget {
  const AnalysisStartNowButton({super.key, required this.onStartNow, required this.onUndo});

  final VoidCallback onStartNow;
  final VoidCallback onUndo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PillButton(
      label: l10n.analysisStartNow,
      style: PillButtonStyle.tonal,
      isSmall: true,
      onPressed: () {
        onStartNow();
        showAppSnackBar(context, message: l10n.analysisStartedNowSnack, onUndo: onUndo);
      },
    );
  }
}

/// The analysis bar (design item 8, prototype `.anx-bar`): 4 high, the analysed share filled in
/// `primary` on a `primary` 18% track, with a light sheen running along the fill. With no song
/// done yet, a 30% piece slides across instead. While waiting for charging it is still and muted.
/// Nothing moves under Android's "Remove animations", and the ticker stops off-screen
/// (`TickerMode`). Screen readers hear "212 of 646 songs analysed".
class AnalysisProgressBar extends StatefulWidget {
  const AnalysisProgressBar({
    super.key,
    required this.state,
    required this.analysedCount,
    required this.songCount,
  });

  final AnalysisIndicatorState state;
  final int analysedCount;
  final int songCount;

  @override
  State<AnalysisProgressBar> createState() => _AnalysisProgressBarState();
}

class _AnalysisProgressBarState extends State<AnalysisProgressBar>
    with SingleTickerProviderStateMixin {
  static const double _height = 4;

  /// One loop holds a whole number of sheen (1.6 s) and sliding-piece (1.5 s) runs, so both
  /// restart together and never jump.
  static const Duration _loop = Duration(seconds: 24);

  late final AnimationController _clock = AnimationController(vsync: this, duration: _loop);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(AnalysisProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMotion();
  }

  bool get _isMoving =>
      widget.state == AnalysisIndicatorState.running && !AppMotion.isReduced(context);

  void _syncMotion() {
    if (_isMoving) {
      if (!_clock.isAnimating) _clock.repeat();
    } else if (_clock.isAnimating || _clock.value != 0) {
      _clock
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isRunning = widget.state == AnalysisIndicatorState.running;
    final songCount = widget.songCount;
    final analysedCount = widget.analysedCount;
    // While running, the headline already says "212 of 646 songs analysed": no second reading.
    final isSaidByHeadline = isRunning && analysedCount > 0;
    return Semantics(
      label: isSaidByHeadline
          ? null
          : AppLocalizations.of(context).analysisSongsAnalysed(analysedCount, songCount),
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            height: _height,
            width: double.infinity,
            child: CustomPaint(
              painter: _AnalysisBarPainter(
                clock: _clock,
                loopSeconds: _loop.inMilliseconds / 1000,
                isMoving: _isMoving,
                isIndeterminate: isRunning && analysedCount == 0,
                fraction: songCount == 0 ? 0 : (analysedCount / songCount).clamp(0, 1).toDouble(),
                trackColor: isRunning
                    ? colors.primary.withValues(alpha: _runningTrackAlpha)
                    : colors.onSurfaceVariant.withValues(alpha: _pausedTrackAlpha),
                fillColor: isRunning ? colors.primary : colors.onSurfaceVariant,
                sheenColor: colors.onPrimary.withValues(alpha: _sheenAlpha),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const double _runningTrackAlpha = 0.18;
const double _pausedTrackAlpha = 0.22;
const double _sheenAlpha = 0.65;

/// The sheen is this share of the fill's width; it runs from one sheen width before the fill to
/// 2.4 sheen widths after its start (CSS `translateX(-100%)` → `translateX(240%)`).
const double _sheenWidthShare = 0.45;
const double _sheenStart = -1;
const double _sheenEnd = 2.4;

/// The sliding piece is this share of the bar and runs from fully left of it to fully right.
const double _pieceWidthShare = 0.30;

class _AnalysisBarPainter extends CustomPainter {
  _AnalysisBarPainter({
    required this.clock,
    required this.loopSeconds,
    required this.isMoving,
    required this.isIndeterminate,
    required this.fraction,
    required this.trackColor,
    required this.fillColor,
    required this.sheenColor,
  }) : super(repaint: clock);

  final Animation<double> clock;
  final double loopSeconds;
  final bool isMoving;
  final bool isIndeterminate;
  final double fraction;
  final Color trackColor;
  final Color fillColor;
  final Color sheenColor;

  /// Seconds into the current run of an animation [period] long, as 0–1.
  double _phase(Duration period) {
    final seconds = clock.value * loopSeconds;
    final periodSeconds = period.inMilliseconds / 1000;
    return (seconds % periodSeconds) / periodSeconds;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height);
    final track = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas
      ..save()
      ..clipRRect(track)
      ..drawRRect(track, Paint()..color = trackColor);

    final Rect fill;
    if (isIndeterminate) {
      final pieceWidth = size.width * _pieceWidthShare;
      final travel = isMoving
          ? Curves.easeInOut.transform(_phase(AppMotion.analysisIndeterminate))
          : 0.0;
      // Still: the piece rests at the start (prototype `.no-motion .anx-bar.indet i`).
      final left = isMoving ? -pieceWidth + travel * (size.width + pieceWidth) : 0.0;
      fill = Rect.fromLTWH(left, 0, pieceWidth, size.height);
    } else {
      fill = Rect.fromLTWH(0, 0, size.width * fraction, size.height);
    }
    if (fill.width > 0) {
      final fillShape = RRect.fromRectAndRadius(fill, radius);
      canvas.drawRRect(fillShape, Paint()..color = fillColor);
      if (isMoving) _paintSheen(canvas, fillShape);
    }
    canvas.restore();
  }

  void _paintSheen(Canvas canvas, RRect fillShape) {
    final fill = fillShape.outerRect;
    final sheenWidth = fill.width * _sheenWidthShare;
    final offset = _sheenStart + (_sheenEnd - _sheenStart) * _phase(AppMotion.analysisSheen);
    final sheen = Rect.fromLTWH(fill.left + offset * sheenWidth, fill.top, sheenWidth, fill.height);
    final transparent = sheenColor.withValues(alpha: 0);
    canvas
      ..save()
      ..clipRRect(fillShape)
      ..drawRect(
        sheen,
        Paint()
          ..shader = LinearGradient(
            colors: [transparent, sheenColor, transparent],
          ).createShader(sheen),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_AnalysisBarPainter old) =>
      old.isMoving != isMoving ||
      old.isIndeterminate != isIndeterminate ||
      old.fraction != fraction ||
      old.trackColor != trackColor ||
      old.fillColor != fillColor ||
      old.sheenColor != sheenColor;
}
