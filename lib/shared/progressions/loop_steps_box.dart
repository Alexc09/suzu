import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';
import '../../core/widgets/chord_sign_text.dart';
import '../../core/widgets/pressable.dart';
import '../../data/chords/own_progression.dart';
import '../song_lists/progression_words.dart' show spokenProgression;
import 'loop_numbers.dart';

/// The loop as it builds (prototype `.po-loop`): a tap on a step picks it. From left to right in every
/// language.
class LoopStepsBox extends StatelessWidget {
  const LoopStepsBox({
    super.key,
    required this.steps,
    required this.pickedIndex,
    required this.onPick,
  });

  final List<OwnStep> steps;
  final int? pickedIndex;
  final ValueChanged<int> onPick;

  static const double _minHeight = 72;
  static const double _gap = 4;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      padding: const EdgeInsets.all(AppSpacing.md),
      constraints: const BoxConstraints(minHeight: _minHeight),
      alignment: steps.isEmpty ? Alignment.center : AlignmentDirectional.centerStart,
      decoration: BoxDecoration(color: colors.surfaceContainer, borderRadius: AppRadii.cardRadius),
      child: steps.isEmpty
          ? Text(
              AppLocalizations.of(context).ownProgressionLoopEmpty,
              textAlign: TextAlign.center,
              style: AppChordsText.progressionChords.copyWith(color: colors.onSurfaceVariant),
            )
          : Wrap(
              textDirection: TextDirection.ltr,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: _gap,
              runSpacing: _gap,
              children: [
                for (final (index, step) in steps.indexed) ...[
                  if (index > 0)
                    ExcludeSemantics(
                      child: Text(
                        '-',
                        style: ProgressionText.stepDash.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ),
                  _StepButton(
                    step: step,
                    position: index + 1,
                    isPicked: index == pickedIndex,
                    onTap: () => onPick(index),
                  ),
                ],
              ],
            ),
    );
  }
}

/// `.po-tok`.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.step,
    required this.position,
    required this.isPicked,
    required this.onTap,
  });

  final OwnStep step;

  /// From 1.
  final int position;
  final bool isPicked;
  final VoidCallback onTap;

  /// 44 in the design; 48 is easier to tap.
  static const double _minWidth = 48;
  static const double _minHeight = 48;
  static const double _ringWidth = 2;
  static const BorderRadius _corners = BorderRadius.all(Radius.circular(12));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final color = isPicked ? colors.onSecondaryContainer : colors.onSurface;
    final style = scaledForSigns(context, ProgressionText.step).copyWith(color: color);
    return Semantics(
      container: true,
      button: true,
      selected: isPicked,
      label: l10n.ownProgressionStepSpoken(position, _spoken(l10n)),
      excludeSemantics: true,
      onTap: onTap,
      child: Pressable(
        onTap: onTap,
        borderRadius: _corners,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: isPicked ? colors.secondaryContainer : colors.surfaceContainerHigh,
            borderRadius: _corners,
            border: isPicked ? Border.all(color: colors.primary, width: _ringWidth) : null,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: _minWidth, minHeight: _minHeight),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text.rich(
                  TextSpan(
                    children: chordTextSpans(_text, size: style.fontSize!, color: color),
                  ),
                  style: style,
                  textDirection: TextDirection.ltr,
                  textScaler: TextScaler.noScaling,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// "6m": only here, where the user picks the kind, the number says it.
  String get _text => step.isMinor == true ? '${step.text}m' : step.text;

  /// "flat 6 minor".
  String _spoken(AppLocalizations l10n) => [
    spokenProgression(l10n, [step.text], null),
    ?switch (step.isMinor) {
      true => l10n.chordsSpokenPart('minor'),
      false => l10n.chordsSpokenPart('major'),
      null => null,
    },
  ].join(' ');
}
