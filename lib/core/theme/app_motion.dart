import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// A named spring from the design (spec §1.7). Mass is 1 for all of them.
@immutable
class AppSpring {
  const AppSpring({
    required this.stiffness,
    required this.dampingRatio,
    required this.settleDuration,
  });

  final double stiffness;
  final double dampingRatio;

  /// Time to settle within 0.2% (from the spec table); used as the length of [curve].
  final Duration settleDuration;

  SpringDescription get description =>
      SpringDescription.withDampingRatio(mass: 1, stiffness: stiffness, ratio: dampingRatio);

  /// The spring as a [Curve] over [settleDuration], for implicit animations
  /// (the prototype does the same with CSS `linear()` curves).
  Curve get curve => SpringCurve(this);
}

/// Evaluates a 0 → 1 spring at `t × settleDuration`, so a spring can drive an implicit animation.
class SpringCurve extends Curve {
  SpringCurve(this.spring) : _simulation = SpringSimulation(spring.description, 0, 1, 0);

  final AppSpring spring;
  final SpringSimulation _simulation;

  @override
  double transformInternal(double t) {
    final seconds = t * spring.settleDuration.inMicroseconds / Duration.microsecondsPerSecond;
    return _simulation.x(seconds);
  }
}

abstract final class AppMotion {
  /// Press release, nav indicator, tab underline, switch thumb, badges, snackbar in, like pop.
  static const bouncy = AppSpring(
    stiffness: 520,
    dampingRatio: 0.62,
    settleDuration: Duration(milliseconds: 433),
  );

  /// Sheets, pages, collapsing rows, list reflow, entrance.
  static const standard = AppSpring(
    stiffness: 700,
    dampingRatio: 0.88,
    settleDuration: Duration(milliseconds: 296),
  );

  /// Cover shared element (mini player ↔ Now playing), lyrics-mode cover morph.
  static const flight = AppSpring(
    stiffness: 420,
    dampingRatio: 0.84,
    settleDuration: Duration(milliseconds: 396),
  );

  /// Equalizer curve morph.
  static const equalizerCurve = AppSpring(
    stiffness: 240,
    dampingRatio: 0.86,
    settleDuration: Duration(milliseconds: 520),
  );

  /// Any tappable shrinks to this scale while pressed.
  static const double pressScale = 0.96;
  static const Duration pressDown = Duration(milliseconds: 90);

  /// A pushed view slides in this far from the right while fading in.
  static const double pushSlide = 56;

  /// The feature tour comes in and goes (tonal-tour.css `.tr`), and its pages slide in from this far.
  static const Duration tourOpen = Duration(milliseconds: 240);
  static const Duration tourClose = Duration(milliseconds: 220);
  static const double tourPageSlide = 48;

  /// Theme hue change (spec §1.1).
  static const Duration hueChange = Duration(milliseconds: 420);
  static const Curve hueChangeCurve = Cubic(0.2, 0, 0, 1);

  static const Duration sheetScrimFade = Duration(milliseconds: 260);

  static const Duration snackbarVisible = Duration(seconds: 4);

  /// A message whose Undo waits while it is touched.
  static const Duration undoSnackbarVisible = Duration(seconds: 5);

  /// Selection mode (design tonal-select.js): a long-press this long without moving starts it.
  static const Duration selectionLongPress = Duration(milliseconds: 450);

  /// EQ & FX: a tapped tile fills or empties; the bar takes the hint's place.
  static const Duration effectChange = Duration(milliseconds: 220);
  static const Curve effectChangeCurve = Cubic(0.2, 0, 0, 1);

  /// EQ & FX: chips and tiles turn pale while the effects are off.
  static const Duration effectsDim = Duration(milliseconds: 260);

  /// An effect's settings grow open below its tile, and the sheet scrolls to show them.
  static const Duration effectSettingsOpen = Duration(milliseconds: 240);

  /// The picked row of an option list and its icon tile change colour.
  static const Duration optionColorChange = Duration(milliseconds: 220);

  /// A removed music place's row folding out of its card (design 2026-12-21).
  static const Duration placeFold = Duration(milliseconds: 200);

  /// A ticked row's tint fading in or out.
  static const Duration selectionTint = Duration(milliseconds: 150);

  /// How long the Undo after "Delete from phone" stays (design `AUTO`): the In-list strip
  /// covers nothing, so it stays longer than the floating cards.
  static const Duration deleteUndoInList = Duration(seconds: 10);

  /// The floating cards: 5 s (design 2026-12-10, old 8 s), for one song and for several.
  static const Duration deleteUndoCard = Duration(seconds: 5);

  /// After a touch or focus that held an Undo, at least this much is left, so it does not vanish
  /// under the finger.
  static const Duration undoLeftAfterHold = Duration(milliseconds: 1200);

  /// Chords: the new chord comes in from the right (tonal-chords.css `chArrive`).
  static const Duration chordChange = Duration(milliseconds: 180);

  /// Chords, piano: the keys' colours go over and the fingers fade over, on a keyboard that stays.
  static const Duration pianoKeys = Duration(milliseconds: 160);

  /// Chords, Cards: the row glides by one card; Table: the table moves by a row.
  static const Duration chordCards = Duration(milliseconds: 260);
  static const Duration chordTable = Duration(milliseconds: 300);

  /// After looking ahead by hand, the view waits this long and then goes back to the song.
  static const Duration chordsLookAhead = Duration(seconds: 3);
  static const Duration chordsGoBack = Duration(milliseconds: 420);

  /// Playing indicator bars bounce with this period (alternate).
  static const Duration playingIndicator = Duration(milliseconds: 900);

  /// …and move one step this often (12 steps a second). Each step makes the app draw a whole
  /// new frame: at 30 a second the Queue page alone used about 18% of a core on a Galaxy S23
  /// while music played (2026-12-06). The bars are 18 dp, so 12 steps still read as bouncing.
  static const Duration playingIndicatorFrame = Duration(milliseconds: 83);

  /// The music map's birds, smoke and windows move one step this often.
  static const Duration mapFrame = Duration(milliseconds: 40);

  /// The music map glides to the neighbourhood that opens, and back out of it.
  static const Duration mapGlide = Duration(milliseconds: 620);
  static const Curve mapGlideCurve = Cubic(0.3, 0.8, 0.25, 1);

  /// A new walk fades in over the music map's town; what it does not go to steps back sooner.
  static const Duration mapWalk = Duration(milliseconds: 1400);
  static const Duration mapOffWalk = Duration(milliseconds: 300);

  /// Loading shimmer loop.
  static const Duration shimmer = Duration(milliseconds: 1100);

  /// Song analysis bar (design item 8): a light sheen runs along the analysed part…
  static const Duration analysisSheen = Duration(milliseconds: 1600);

  /// …and with no song done yet, a short piece slides across the bar.
  static const Duration analysisIndeterminate = Duration(milliseconds: 1500);

  /// Under Android's "Remove animations" only plain fades of about this length remain.
  static const Duration reducedMotionFade = Duration(milliseconds: 200);

  /// True when the user asked Android to remove animations.
  static bool isReduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}

/// Gesture thresholds from spec §6.12.
abstract final class AppGestures {
  /// Mini player: a horizontal drag longer than this starts a swipe.
  static const double miniPlayerSwipeStart = 8;

  /// Mini player: skip when dragged further than this share of its width…
  static const double miniPlayerSkipFraction = 0.28;

  /// …or flicked faster than this, in dp per second (0.45 dp/ms).
  static const double miniPlayerSkipVelocity = 450;

  /// Now playing: a drag down further than this closes it…
  static const double nowPlayingCloseDistance = 140;

  /// …or a flick faster than this, in dp per second (0.55 dp/ms).
  static const double nowPlayingCloseVelocity = 550;

  /// Queue: swipe this share of a row's width to remove it.
  static const double queueSwipeRemoveFraction = 0.35;
}
