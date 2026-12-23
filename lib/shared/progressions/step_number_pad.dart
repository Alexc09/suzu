import 'package:flutter/material.dart';

import '../../core/glass/glass.dart';
import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/pressable.dart';
import '../../data/chords/own_progression.dart';
import 'loop_numbers.dart';

/// The keys 1 to 7 and the delete key (prototype `.po-pad`), as on a phone also in a language that runs
/// from right to left.
class StepNumberPad extends StatelessWidget {
  const StepNumberPad({
    super.key,
    required this.onNumber,
    required this.onDelete,
    this.pickedIndex,
  });

  /// Null: the loop is full.
  final ValueChanged<int>? onNumber;

  /// Null: there is nothing to delete.
  final VoidCallback? onDelete;

  /// The step that the delete key removes.
  final int? pickedIndex;

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 12, 16, 0);
  static const double _gap = 8;
  static const int _columns = 4;
  static const int _numbers = 7;
  static const double _deleteIconSize = 24;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onNumber = this.onNumber;
    final pickedIndex = this.pickedIndex;
    final keys = [
      for (var number = 1; number <= _numbers; number++)
        _PadKey(
          label: '$number',
          onTap: onNumber == null ? null : () => onNumber(number),
          child: Text('$number', style: ProgressionText.key),
        ),
      _PadKey(
        label: pickedIndex == null
            ? l10n.ownProgressionRemoveLast
            : l10n.ownProgressionRemoveStep(pickedIndex + 1),
        isOutlined: true,
        onTap: onDelete,
        child: const Icon(AppIcons.backspace, size: _deleteIconSize),
      ),
    ];
    return Padding(
      padding: _margin,
      child: Column(
        spacing: _gap,
        children: [
          for (var start = 0; start < keys.length; start += _columns)
            Row(
              textDirection: TextDirection.ltr,
              spacing: _gap,
              children: [
                for (final key in keys.sublist(start, start + _columns)) Expanded(child: key),
              ],
            ),
        ],
      ),
    );
  }
}

/// `.po-key`.
class _PadKey extends StatelessWidget {
  const _PadKey({
    required this.label,
    required this.onTap,
    required this.child,
    this.isOutlined = false,
  });

  /// For the screen reader.
  final String label;
  final VoidCallback? onTap;
  final Widget child;
  final bool isOutlined;

  static const double _height = 56;
  static const BorderRadius _corners = BorderRadius.all(Radius.circular(16));
  static const double _disabledOpacity = 0.38;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      button: true,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? _disabledOpacity : 1,
        child: Pressable(
          onTap: onTap,
          borderRadius: _corners,
          child: Container(
            constraints: const BoxConstraints(minHeight: _height),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isOutlined ? null : colors.surfaceContainer,
              borderRadius: _corners,
              border: isOutlined ? Border.all(color: colors.outlineVariant) : null,
            ),
            child: IconTheme.merge(
              data: IconThemeData(color: colors.onSurface),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: colors.onSurface),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Quality {
  major(false),
  minor(true),
  either(null);

  const _Quality(this.isMinor);

  final bool? isMinor;
}

/// "Step 2", ♭ ♮ ♯ and Major, Minor, Either (prototype `.po-stepbar`).
class PickedStepBar extends StatelessWidget {
  const PickedStepBar({
    super.key,
    required this.step,
    required this.position,
    required this.onAccidental,
    required this.onQuality,
  });

  final OwnStep step;

  /// From 1.
  final int position;
  final ValueChanged<int> onAccidental;
  final ValueChanged<bool?> onQuality;

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(16, 12, 16, 0);
  static const double _labelEnd = 4;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: _margin,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: _labelEnd),
            child: Text(
              l10n.ownProgressionStep(position),
              style: ProgressionText.stepLabel.copyWith(color: context.colors.onSurfaceVariant),
            ),
          ),
          GlassChoice<int>(
            semanticLabel: l10n.ownProgressionSignChoice,
            options: const [(-1, '♭'), (0, '♮'), (1, '♯')],
            spokenOf: (accidental) => switch (accidental) {
              < 0 => l10n.ownProgressionFlat,
              0 => l10n.ownProgressionNatural,
              _ => l10n.ownProgressionSharp,
            },
            picked: step.accidental,
            onPicked: onAccidental,
            fillsWidth: false,
          ),
          GlassChoice<_Quality>(
            semanticLabel: l10n.ownProgressionKindChoice,
            options: [
              (_Quality.major, l10n.ownProgressionMajor),
              (_Quality.minor, l10n.ownProgressionMinor),
              (_Quality.either, l10n.ownProgressionEither),
            ],
            picked: _Quality.values.singleWhere((quality) => quality.isMinor == step.isMinor),
            onPicked: (quality) => onQuality(quality.isMinor),
            fillsWidth: false,
          ),
        ],
      ),
    );
  }
}
