import 'package:flutter/material.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/option_rows.dart';

/// One value (design `.sp-vals .srow`: min 56, padding 10 16): its name, an optional line under
/// it ("Electronic · 23 songs"), and a checkbox, or a radio button when only one may be picked.
class RuleValueRow extends StatelessWidget {
  const RuleValueRow({
    super.key,
    required this.label,
    required this.isPicked,
    required this.onTap,
    this.sub,
    this.spokenLabel,
    this.isRadio = false,
  });

  final String label;

  /// For the screen reader, in place of [label].
  final String? spokenLabel;
  final String? sub;
  final bool isPicked;
  final bool isRadio;
  final VoidCallback onTap;

  static const double _minHeight = 56;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      enabled: isRadio ? null : true,
      checked: isRadio ? null : isPicked,
      selected: isRadio ? isPicked : null,
      inMutuallyExclusiveGroup: isRadio ? true : null,
      child: OptionRow(
        title: label,
        spokenTitle: spokenLabel,
        subtitle: sub,
        isPicked: isRadio && isPicked,
        minHeight: _minHeight,
        isChoice: true,
        onTap: onTap,
        // A 24 dp icon: the whole row takes the tap.
        trailing: ExcludeSemantics(
          child: Icon(
            switch ((isRadio, isPicked)) {
              (true, true) => AppIcons.radioButtonChecked,
              (true, false) => AppIcons.radioButtonUnchecked,
              (false, true) => AppIcons.checkBox,
              (false, false) => AppIcons.checkBoxOutlineBlank,
            },
            fill: !isRadio && isPicked ? 1 : 0,
            color: isPicked ? colors.primary : colors.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
