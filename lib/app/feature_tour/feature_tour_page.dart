import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/balanced_text.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/whole_words.dart';
import '../../features/onboarding/onboarding_step_layout.dart';
import '../../features/onboarding/progress_dot.dart';
import 'all_features_page.dart';
import 'effects_picture.dart';
import 'tour_pictures.dart';

typedef _TourFeature = ({String title, String text, Widget picture});

List<_TourFeature> _tourFeatures(AppLocalizations l10n) => [
  (
    title: l10n.featureTourAnalysisTitle,
    text: l10n.featureTourAnalysisText,
    picture: const SongAnalysisPicture(),
  ),
  (
    title: l10n.featureTourSmartTitle,
    text: l10n.featureTourSmartText,
    picture: const SmartPlaylistPicture(),
  ),
  (
    title: l10n.featureTourEffectsTitle,
    text: l10n.featureTourEffectsText,
    picture: const EffectsPicture(),
  ),
  (
    title: l10n.featureTourChordsTitle,
    text: l10n.featureTourChordsText,
    picture: const ChordsPicture(),
  ),
  (
    title: l10n.featureTourSimilarTitle,
    text: l10n.featureTourSimilarText,
    picture: const SimilarSongsPicture(),
  ),
];

bool _isLandscape(BuildContext context) =>
    MediaQuery.orientationOf(context) == Orientation.landscape;

/// The feature tour right after the first-start setup (tonal-tour.js, "One per page"): one feature
/// on each page, with Next, a swipe or a dot to go to another. Android's Back goes to the page
/// before, and closes the tour on the first.
class FeatureTourPage extends StatefulWidget {
  const FeatureTourPage({super.key});

  static const double _rise = 24;
  static const double _leavingScale = 0.98;

  static Route<void> route(BuildContext context) {
    final isReduced = AppMotion.isReduced(context);
    return PageRouteBuilder<void>(
      transitionDuration: isReduced ? Duration.zero : AppMotion.tourOpen,
      reverseTransitionDuration: isReduced ? Duration.zero : AppMotion.tourClose,
      pageBuilder: (_, _, _) => const FeatureTourPage(),
      transitionsBuilder: (_, animation, _, child) => AnimatedBuilder(
        animation: animation,
        builder: (_, child) {
          final shown = Curves.easeOut.transform(animation.value);
          final isLeaving = animation.status == AnimationStatus.reverse;
          return Opacity(
            opacity: shown,
            child: Transform.translate(
              offset: Offset(0, isLeaving ? 0 : _rise * (1 - shown)),
              child: Transform.scale(
                scale: isLeaving ? _leavingScale + (1 - _leavingScale) * shown : 1,
                child: child,
              ),
            ),
          );
        },
        child: child,
      ),
    );
  }

  @override
  State<FeatureTourPage> createState() => _FeatureTourPageState();
}

class _FeatureTourPageState extends State<FeatureTourPage> with SingleTickerProviderStateMixin {
  /// A sideways drag shorter than this does not change the page.
  static const double _swipeDistance = 48;

  int _index = 0;

  /// 1: the page now came after the one before it, -1: before it.
  int _direction = 1;
  double _dragged = 0;

  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: AppMotion.standard.settleDuration,
    value: 1,
  );

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _goTo(int index, {required int count}) {
    if (index == _index || index < 0 || index >= count) return;
    setState(() {
      _direction = index > _index ? 1 : -1;
      _index = index;
    });
    AppMotion.isReduced(context) ? _slide.value = 1 : _slide.forward(from: 0);
  }

  void _endSwipe({required int count}) {
    if (_dragged.abs() <= _swipeDistance) return;
    final isRightToLeft = Directionality.of(context) == TextDirection.rtl;
    final isForward = (_dragged < 0) != isRightToLeft;
    _goTo(_index + (isForward ? 1 : -1), count: count);
  }

  void _close() => Navigator.of(context).pop();

  void _seeAll() => Navigator.of(
    context,
  ).pushReplacement(MaterialPageRoute<void>(builder: (_) => const AllFeaturesPage()));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final features = _tourFeatures(l10n);
    final count = features.length;
    final feature = features[_index];
    final isLast = _index == count - 1;
    final theme = Theme.of(context);
    return PopScope(
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _goTo(_index - 1, count: count);
      },
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: l10n.featureTourLabel,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          excludeFromSemantics: true,
          onHorizontalDragStart: (_) => _dragged = 0,
          onHorizontalDragUpdate: (drag) => _dragged += drag.primaryDelta!,
          onHorizontalDragEnd: (_) => _endSwipe(count: count),
          child: Theme(
            // The setup's last message ("All set. …") floats above the buttons.
            data: theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(
                insetPadding: theme.snackBarTheme.insetPadding?.copyWith(bottom: 0),
              ),
            ),
            child: Scaffold(
              bottomNavigationBar: _sliding(
                _Buttons(
                  children: isLast
                      ? [
                          _button(l10n.featureTourDone, _close),
                          _button(l10n.featureTourSeeAll, _seeAll, style: PillButtonStyle.outline),
                        ]
                      : [_button(l10n.featureTourNext, () => _goTo(_index + 1, count: count))],
                ),
              ),
              body: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _TourBar(
                      titles: [for (final feature in features) feature.title],
                      index: _index,
                      onDot: (index) => _goTo(index, count: count),
                      onSkip: isLast ? null : _close,
                    ),
                    Expanded(
                      child: _sliding(_FeatureView(key: ValueKey(_index), feature: feature)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _button(
    String label,
    VoidCallback onPressed, {
    PillButtonStyle style = PillButtonStyle.filled,
  }) => PillButton(
    label: label,
    onPressed: onPressed,
    style: style,
    height: OnboardingStepLayout.buttonMinHeight,
  );

  Widget _sliding(Widget child) => AnimatedBuilder(
    animation: _slide,
    builder: (context, child) {
      final shown = AppMotion.standard.curve.transform(_slide.value);
      final side = Directionality.of(context) == TextDirection.rtl ? -_direction : _direction;
      return Opacity(
        opacity: shown.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(AppMotion.tourPageSlide * side * (1 - shown), 0),
          child: child,
        ),
      );
    },
    child: child,
  );
}

/// The dots in the middle, each a button to its page, and Skip at the end (prototype `.tr-bar`).
class _TourBar extends StatelessWidget {
  const _TourBar({
    required this.titles,
    required this.index,
    required this.onDot,
    required this.onSkip,
  });

  final List<String> titles;
  final int index;
  final ValueChanged<int> onDot;

  /// Null on the last page, which has no Skip.
  final VoidCallback? onSkip;

  static const double _sidePadding = 8;
  static const double _dotWidth = 24;
  static const double _currentDotWidth = 40;
  static const double _skipMinWidth = 64;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onSkip = this.onSkip;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.topBarHeight),
      padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
      child: Row(
        children: [
          const Expanded(child: SizedBox.shrink()),
          for (final (position, title) in titles.indexed)
            Semantics(
              button: true,
              // The current step of the tour.
              selected: position == index,
              label: l10n.featureTourDot(position + 1, titles.length, title),
              onTap: () => onDot(position),
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => onDot(position),
                radius: _dotWidth / 2,
                child: SizedBox(
                  width: position == index ? _currentDotWidth : _dotWidth,
                  height: AppSizes.minTouchTarget,
                  child: Center(
                    child: ProgressDot(isCurrent: position == index, isDone: position < index),
                  ),
                ),
              ),
            ),
          Expanded(
            child: onSkip == null
                ? const SizedBox.shrink()
                : Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: onSkip,
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.onSurface,
                        minimumSize: const Size(_skipMinWidth, AppSizes.minTouchTarget),
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                      ),
                      child: WholeWords.oneLine(child: Text(l10n.featureTourSkip)),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

/// The picture, the title and the text of one feature (prototype `.tr-body`).
class _FeatureView extends StatelessWidget {
  const _FeatureView({super.key, required this.feature});

  final _TourFeature feature;

  static const EdgeInsets _textPadding = EdgeInsets.fromLTRB(24, 8, 24, 12);
  static const double _titleLetterSpacing = -0.28;
  static const double _textGap = 10;
  static const double _textSize = 16;
  static const double _textLineHeight = 24;

  /// The title is 28 already: at 200% its longest word would not fit a line of a narrow phone.
  static const double _largestTitleScale = 1.7;

  @override
  Widget build(BuildContext context) {
    final picture = TourPictureFrame(child: feature.picture);
    if (!_isLandscape(context)) {
      return ListView(padding: EdgeInsets.zero, children: [picture, _words(context)]);
    }
    // Under the picture, the title would start below the end of the screen.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: SizedBox(width: constraints.maxWidth, child: picture),
            ),
          ),
        ),
        Expanded(child: SingleChildScrollView(child: _words(context))),
      ],
    );
  }

  Widget _words(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final titleStyle = textTheme.headlineMedium!.copyWith(
      color: colors.onSurface,
      letterSpacing: _titleLetterSpacing,
    );
    return Padding(
      padding: _textPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _textGap,
        children: [
          Semantics(
            header: true,
            // Next stays under the screen reader's focus, so the new page says what it is.
            liveRegion: true,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: _largestTitleScale,
              // Large words leave no lines to balance, only words to keep whole.
              child: MediaQuery.textScalerOf(context).scale(1) > 1
                  ? WholeWords(child: Text(feature.title, style: titleStyle))
                  : BalancedText(feature.title, style: titleStyle),
            ),
          ),
          Text(
            feature.text,
            style: textTheme.bodyLarge?.copyWith(
              fontSize: _textSize,
              height: _textLineHeight / _textSize,
              fontWeight: FontWeight.w400,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Prototype `.tr-foot`.
class _Buttons extends StatelessWidget {
  const _Buttons({required this.children});

  final List<Widget> children;

  static const EdgeInsets _padding = EdgeInsets.fromLTRB(16, 12, 16, 16);

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: _padding,
      child: _isLandscape(context)
          ? Row(
              spacing: AppSpacing.sm,
              children: [for (final button in children) Expanded(child: button)],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: children,
            ),
    ),
  );
}
