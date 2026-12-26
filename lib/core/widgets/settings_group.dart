import 'package:flutter/material.dart';

import '../glass/glass.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';
import 'option_rows.dart';

export 'action_rows.dart';
export 'option_rows.dart';

/// A `primary` label above an [OptionList]. An empty [label] leaves the label line out, so a group
/// without a name sits one gap below the one above.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    required this.label,
    required this.children,
    this.bottom = AppSpacing.lg,
  });

  final String label;
  final List<Widget> children;

  /// Space below the rows: [ActionRows.gapToCard] when actions follow the card.
  final double bottom;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (label.isNotEmpty) GroupLabel(label),
      OptionList(bottom: bottom, children: children),
    ],
  );
}

/// The `primary` label above a group (design `.sgroup-h`), announced as a header. A part of its own for
/// the screen reader: else it takes the texts of the rows below along.
class GroupLabel extends StatelessWidget {
  const GroupLabel(this.label, {super.key});

  final String label;

  /// Design `.sgroup-h { font: 650 13px/1 }`: the line is only as tall as the text.
  static const double _lineHeight = 1;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.textSide,
      AppSpacing.md,
      AppSpacing.textSide,
      AppSpacing.sm,
    ),
    child: Semantics(
      container: true,
      header: true,
      child: Text(
        label,
        style: context.appText.groupLabel.copyWith(
          color: context.colors.primary,
          height: _lineHeight,
        ),
      ),
    ),
  );
}

/// A settings row with a switch; the whole row is the tap target (spec §2 "Switch").
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.subtitleRoomFor = const [],
    this.isTopAligned = false,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;

  /// See [OptionRow.subtitleRoomFor].
  final List<String> subtitleRoomFor;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// See [OptionRow.isTopAligned].
  final bool isTopAligned;

  static final double _trackTopInTouchBox =
      (AppSizes.minTouchTarget - GlassSwitchValues.track.height) / 2;

  /// Design `.stg-media .switch { margin-top: 4px }`: the track starts 4 below the row's text top.
  static const double _topAlignedTrackTop = 4;

  @override
  Widget build(BuildContext context) {
    final toggle = GlassSwitch(value: value, onChanged: onChanged);
    return MergeSemantics(
      child: OptionRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        subtitleRoomFor: subtitleRoomFor,
        isTopAligned: isTopAligned,
        isChoice: true,
        onTap: () => onChanged(!value),
        trailing: isTopAligned
            ? Transform.translate(
                offset: Offset(0, _topAlignedTrackTop - _trackTopInTouchBox),
                child: toggle,
              )
            : toggle,
      ),
    );
  }
}
