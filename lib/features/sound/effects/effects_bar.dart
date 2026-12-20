import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/glass/glass.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/sound/effects_controller.dart';
import '../../../shared/effects/effects_wording.dart';

/// "Effects", what is on, the switch and Clear. Until something is set the hint stands in its
/// place, so nothing moves under the finger.
class EffectsBar extends ConsumerStatefulWidget {
  const EffectsBar({super.key, required this.isLargeText, required this.onCleared});

  /// Clear goes under the words.
  final bool isLargeText;
  final ValueChanged<EffectsSnapshot> onCleared;

  @override
  ConsumerState<EffectsBar> createState() => _EffectsBarState();
}

class _EffectsBarState extends ConsumerState<EffectsBar> {
  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 0, 16, 8);
  static const EdgeInsets _hintPadding = EdgeInsets.fromLTRB(24, 0, 24, 8);

  /// The bar keeps its words while it goes.
  String _line = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(effectsSummaryProvider);
    final isSet = summary.isAnySet;
    if (isSet) _line = EffectsWording(l10n).line(summary);
    final duration = AppMotion.isReduced(context) ? Duration.zero : AppMotion.effectChange;
    Widget shown({required bool isShown, required Widget child}) => IgnorePointer(
      ignoring: !isShown,
      child: ExcludeSemantics(
        excluding: !isShown,
        child: ExcludeFocus(
          excluding: !isShown,
          child: AnimatedOpacity(opacity: isShown ? 1 : 0, duration: duration, child: child),
        ),
      ),
    );
    return Stack(
      alignment: AlignmentDirectional.centerStart,
      children: [
        shown(
          isShown: isSet,
          child: Padding(
            padding: _margin,
            child: _Bar(
              line: _line,
              isOn: summary.isOn || !isSet,
              isLargeText: widget.isLargeText,
              onChanged: (isOn) {
                HapticFeedback.selectionClick();
                ref.read(effectsProvider.notifier).setOn(isOn: isOn);
              },
              onClear: () => widget.onCleared(ref.read(effectsProvider.notifier).clear()),
            ),
          ),
        ),
        shown(
          isShown: !isSet,
          child: Padding(
            padding: _hintPadding,
            child: Text(
              l10n.effectsHint,
              style: AppEffectsText.hint.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.line,
    required this.isOn,
    required this.isLargeText,
    required this.onChanged,
    required this.onClear,
  });

  final String line;
  final bool isOn;
  final bool isLargeText;
  final ValueChanged<bool> onChanged;
  final VoidCallback onClear;

  static const double _minHeight = 72;
  static const double _elevation = 1;
  static const EdgeInsetsDirectional _padding = EdgeInsetsDirectional.fromSTEB(24, 6, 4, 6);
  static const EdgeInsetsDirectional _largePadding = EdgeInsetsDirectional.fromSTEB(24, 6, 20, 6);
  static const EdgeInsetsDirectional _clearMargin = EdgeInsetsDirectional.only(end: 8);
  static const EdgeInsetsDirectional _largeClearMargin = EdgeInsetsDirectional.fromSTEB(
    12,
    0,
    12,
    4,
  );
  static const BorderRadius _radius = BorderRadius.all(Radius.circular(AppRadii.large));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final ink = colors.onSecondaryContainer;
    final main = MergeSemantics(
      child: InkWell(
        borderRadius: _radius,
        onTap: () => onChanged(!isOn),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: _minHeight),
          child: Padding(
            padding: isLargeText ? _largePadding : _padding,
            child: Row(
              spacing: AppSpacing.md,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.effectsBarTitle,
                        style: AppEffectsText.barTitle.copyWith(color: ink),
                      ),
                      Text(line, style: AppEffectsText.barLine.copyWith(color: ink)),
                    ],
                  ),
                ),
                GlassSwitch(value: isOn, onChanged: onChanged, surface: colors.secondaryContainer),
              ],
            ),
          ),
        ),
      ),
    );
    final clear = Padding(
      padding: isLargeText ? _largeClearMargin : _clearMargin,
      child: Semantics(
        button: true,
        label: l10n.effectsClearLabel,
        onTap: onClear,
        excludeSemantics: true,
        child: TextButton(
          onPressed: onClear,
          style: TextButton.styleFrom(
            foregroundColor: ink,
            minimumSize: const Size(AppSizes.minTouchTarget, AppSizes.minTouchTarget),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            textStyle: AppEffectsText.clear,
          ),
          child: Text(l10n.effectsClear),
        ),
      ),
    );
    return Material(
      color: colors.secondaryContainer,
      elevation: _elevation,
      borderRadius: _radius,
      child: isLargeText
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [main, clear])
          : Row(
              children: [
                Expanded(child: main),
                clear,
              ],
            ),
    );
  }
}
