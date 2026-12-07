import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_motion.dart';
import '../../data/config/tuning.dart';
import 'sound_format.dart';
import 'sound_pills.dart';

/// The preset chips, and "Custom" while the sound is no preset.
class SoundPresetChips extends StatelessWidget {
  const SoundPresetChips({super.key, required this.preset, required this.onPreset});

  final String preset;
  final ValueChanged<String> onPreset;

  static const double _verticalPadding = 4;
  static const double _gap = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = SoundFormat(l10n);
    return Semantics(
      label: l10n.soundPresetsLabel,
      container: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _verticalPadding),
        child: Wrap(
          spacing: _gap,
          runSpacing: AppSpacing.sm,
          children: [
            for (final id in SoundTuning.presetIds)
              SoundPresetChip(
                label: format.presetName(id),
                isSelected: preset == id,
                onTap: () => onPreset(id),
              ),
            _PopIn(
              isShown: !SoundTuning.presetIds.contains(preset),
              child: SoundPresetChip(label: l10n.soundPresetCustom, isSelected: true, onTap: () {}),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pops its child in when it starts to show. The child keeps its place while hidden, so it never
/// pushes the sliders down during a drag.
class _PopIn extends StatefulWidget {
  const _PopIn({required this.isShown, required this.child});

  final bool isShown;
  final Widget child;

  @override
  State<_PopIn> createState() => _PopInState();
}

class _PopInState extends State<_PopIn> with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 420);
  static const double _startScale = 0.9;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: _duration,
    value: 1,
  );
  late final Animation<double> _progress = _pop.drive(CurveTween(curve: AppMotion.bouncy.curve));

  @override
  void didUpdateWidget(_PopIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.isShown || oldWidget.isShown) return;
    if (AppMotion.isReduced(context)) {
      _pop.value = 1;
    } else {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Visibility(
    visible: widget.isShown,
    maintainSize: true,
    maintainState: true,
    maintainAnimation: true,
    child: FadeTransition(
      // The spring swings past 1, an opacity can't.
      opacity: _progress.drive(
        Animatable<double>.fromCallback((progress) => progress.clamp(0.0, 1.0)),
      ),
      child: ScaleTransition(
        scale: _progress.drive(Tween(begin: _startScale, end: 1)),
        child: widget.child,
      ),
    ),
  );
}
