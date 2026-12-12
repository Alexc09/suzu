import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:music_player/core/l10n/app_localizations.dart';
import 'package:music_player/core/theme/app_colors.dart';
import 'package:music_player/core/theme/app_dimensions.dart';
import 'package:music_player/core/theme/app_theme.dart';
import 'package:music_player/core/widgets/pill_button.dart';
import 'package:music_player/core/widgets/song_cover.dart';
import 'package:music_player/core/widgets/suzu_icon.dart';
import 'package:music_player/core/widgets/suzu_wordmark.dart';

import 'onboarding_step_layout.dart';

/// Welcome (design item 14): the icon and the wordmark side by side, a fan of 5 covers, the title
/// and "Get started".
class WelcomeStep extends StatelessWidget {
  const WelcomeStep({super.key, required this.onStart});

  final VoidCallback onStart;

  static const double _iconSize = 56;
  static const double _iconGap = 12;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OnboardingStepLayout(
      content: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.sm,
            AppSpacing.xl,
            0,
          ),
          child: Row(
            children: [
              const SuzuIcon(size: _iconSize),
              const SizedBox(width: _iconGap),
              SuzuWordmark(style: context.appText.wordmarkWelcome),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: _CoverFan(),
        ),
        OnboardingStepHeader(
          title: l10n.onboardingWelcomeTitle,
          message: l10n.onboardingWelcomeBody,
        ),
      ],
      buttons: [
        PillButton(label: l10n.onboardingGetStarted, onPressed: onStart),
      ],
    );
  }
}

/// One cover of the fan: where its top-left corner goes as a fraction of its own size from the
/// fan's centre, its turn in degrees, its scale and its stacking order (prototype `.ob-cv0`–`4`).
typedef _FanCover = ({
  double size,
  double radius,
  Offset shift,
  double degrees,
  double scale,
});

/// Five covers fanned out, drawn back to front (prototype `.ob-hero`). The library can't be read
/// before music access is on, so these are the app's default covers.
class _CoverFan extends StatelessWidget {
  const _CoverFan();

  static const double _height = 260;
  static const double _bigSize = 156;
  static const double _bigRadius = 26;
  static const double _size = 132;
  static const double _radius = 22;
  static const double _backScale = 0.82;

  // Back row first, the big centre cover last (z-index 1, 2, then 3 in the prototype).
  static const List<_FanCover> _covers = [
    (
      size: _size,
      radius: _radius,
      shift: Offset(-1.12, -0.06),
      degrees: 8,
      scale: _backScale,
    ),
    (
      size: _size,
      radius: _radius,
      shift: Offset(0.14, -0.04),
      degrees: -9,
      scale: _backScale,
    ),
    (
      size: _size,
      radius: _radius,
      shift: Offset(-1.28, -0.62),
      degrees: -12,
      scale: 1,
    ),
    (
      size: _size,
      radius: _radius,
      shift: Offset(0.28, -0.60),
      degrees: 10,
      scale: 1,
    ),
    (
      size: _bigSize,
      radius: _bigRadius,
      shift: Offset(-0.5, -0.5),
      degrees: -3,
      scale: 1,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final shadows = AppColors.of(context).shadows;
    return ExcludeSemantics(
      child: SizedBox(
        height: _height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final centre = Offset(constraints.maxWidth / 2, _height / 2);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (final (index, cover) in _covers.indexed)
                  Positioned(
                    left: centre.dx + cover.shift.dx * cover.size,
                    top: centre.dy + cover.shift.dy * cover.size,
                    child: Transform.rotate(
                      angle: cover.degrees * math.pi / 180,
                      child: Transform.scale(
                        scale: cover.scale,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(cover.radius),
                            boxShadow: shadows,
                          ),
                          child: SongCover(
                            // Fixed keys give each cover its own steady colour; a blank
                            // title leaves the disc without a letter.
                            art: CoverArt(
                              seedKey: 'welcome-cover-$index',
                              title: ' ',
                            ),
                            size: cover.size,
                            radius: cover.radius,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
