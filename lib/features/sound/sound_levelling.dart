import 'package:flutter/material.dart';

import 'package:music_player/core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/whole_words.dart';
import '../../platform/models.dart';
import 'sound_pills.dart';

/// Loudness levelling: switch, then Target Quiet / Normal / Loud and its caption, and Soften loud
/// parts.
class LevellingGroup extends StatefulWidget {
  const LevellingGroup({
    super.key,
    required this.sound,
    required this.targets,
    required this.isFlashing,
    required this.onLevelling,
    required this.onTarget,
    required this.onSoftening,
  });

  final OutputSound sound;
  final List<double> targets;

  /// Turns true when Settings › Loudness levelling opened the page: a 3 dp `primary` ring
  /// fades in and out once.
  final bool isFlashing;
  final ValueChanged<bool> onLevelling;
  final ValueChanged<double> onTarget;
  final ValueChanged<bool> onSoftening;

  @override
  State<LevellingGroup> createState() => _LevellingGroupState();
}

class _LevellingGroupState extends State<LevellingGroup> with SingleTickerProviderStateMixin {
  /// S.css `sndFlash`: 1400 ms after a 200 ms wait, ring at 25 %, ease-out in each part.
  static const Duration _flashDelay = Duration(milliseconds: 200);
  static const Duration _flashLength = Duration(milliseconds: 1400);
  static const double _flashPeak = 0.25;
  static const double _ringWidth = 3;

  late final AnimationController _flash;

  @override
  void initState() {
    super.initState();
    _flash = AnimationController(vsync: this, duration: _flashLength);
    if (widget.isFlashing) _startFlash();
  }

  @override
  void didUpdateWidget(LevellingGroup oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFlashing && !oldWidget.isFlashing) _startFlash();
  }

  void _startFlash() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || AppMotion.isReduced(context)) return;
      await Future<void>.delayed(_flashDelay);
      if (mounted) _flash.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  /// 0 → 1 over the first quarter, then back to 0, each part eased out.
  static double _ringStrength(double t) {
    if (t <= 0 || t >= 1) return 0;
    if (t < _flashPeak) return Curves.easeOut.transform(t / _flashPeak);
    return 1 - Curves.easeOut.transform((t - _flashPeak) / (1 - _flashPeak));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final sound = widget.sound;
    final isReduced = AppMotion.isReduced(context);
    final Widget options = !sound.isLevellingOn
        ? const SizedBox(width: double.infinity)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(56, 0, 16, AppSpacing.xs),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 2, bottom: AppSpacing.sm),
                      child: Text(
                        l10n.soundTarget,
                        style: context.appText.note.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                    SoundTargetButtons(
                      targets: widget.targets,
                      selected: sound.targetLufs,
                      onChanged: widget.onTarget,
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpacing.sm),
                      child: Text(
                        l10n.soundTargetCaption,
                        style: context.appText.caption.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
              _SwitchRow(
                icon: AppIcons.compress,
                title: l10n.soundSoftening,
                subtitle: l10n.soundSofteningSubtitle,
                value: sound.isSofteningOn,
                onChanged: widget.onSoftening,
              ),
            ],
          );
    final group = Container(
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: AppRadii.cardRadius),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SwitchRow(
              icon: AppIcons.equalizer,
              title: l10n.soundLevelling,
              subtitle: l10n.soundLevellingSubtitle,
              value: sound.isLevellingOn,
              onChanged: widget.onLevelling,
            ),
            // A zero-length AnimatedSize re-dirties its own layout, so reduced motion skips it.
            if (isReduced)
              options
            else
              AnimatedSize(
                duration: AppMotion.standard.settleDuration,
                curve: AppMotion.standard.curve,
                alignment: Alignment.topCenter,
                child: options,
              ),
          ],
        ),
      ),
    );
    // Under reduced motion the ring shows still while the page asks for it, with no fade.
    if (isReduced) {
      return DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: AppRadii.cardRadius,
          border: Border.all(
            color: widget.isFlashing ? colors.primary : Colors.transparent,
            width: _ringWidth,
            strokeAlign: BorderSide.strokeAlignOutside,
          ),
        ),
        child: group,
      );
    }
    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) {
        final strength = _ringStrength(_flash.value);
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: AppRadii.cardRadius,
            boxShadow: [
              if (strength > 0)
                BoxShadow(
                  color: colors.primary.withValues(alpha: strength),
                  spreadRadius: _ringWidth * strength,
                ),
            ],
          ),
          child: child,
        );
      },
      child: group,
    );
  }
}

/// A switch of the group: the whole row flips it. Without an [icon] the text stays in line with the
/// row that has one.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// `.srow`: 16 between the icon, the text and the switch.
  static const double _gap = 16;
  static const double _minHeight = 64;
  static const double _iconSize = 24;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 10),
            child: Row(
              children: [
                Icon(icon, size: _iconSize, color: colors.onSurfaceVariant),
                const SizedBox(width: _gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WholeWords(
                        child: Text(
                          title,
                          style: context.appText.rowTitle.copyWith(color: colors.onSurface),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: _gap),
                GlassSwitch(value: value, onChanged: onChanged, surface: colors.surfaceContainer),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
