import 'package:flutter/material.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_theme.dart';

/// A settings group (spec §2 "Settings row"): a `primary` label above a `surfaceContainer`
/// block (radius 16, side margin 16) whose rows are split by 55% dividers. An empty [label]
/// leaves the label line out, so a group without a name sits one gap below the one above.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.label, required this.children});

  final String label;
  final List<Widget> children;

  static const double _dividerOpacity = 0.55;

  /// Design `13px/1`.
  static const double _labelLineHeight = 1;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: colors.outlineVariant.withValues(alpha: _dividerOpacity),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (label.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.textSide,
              AppSpacing.md,
              AppSpacing.textSide,
              AppSpacing.sm,
            ),
            child: Semantics(
              header: true,
              // Design `.sgroup-h { font: 650 13px/1 }`: the line is only as tall as the text.
              child: Text(
                label,
                style: context.appText.groupLabel.copyWith(
                  color: colors.primary,
                  height: _labelLineHeight,
                ),
              ),
            ),
          ),
        Container(
          margin: const EdgeInsets.fromLTRB(
            AppSpacing.listSide,
            0,
            AppSpacing.listSide,
            AppSpacing.lg,
          ),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: colors.surfaceContainer,
            borderRadius: AppRadii.cardRadius,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, child) in children.indexed) ...[if (index > 0) divider, child],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One settings row: muted icon 24, title and optional subtitle, and an optional trailing part
/// (chevron, switch). [below] sits under the title, for segmented buttons and tiles.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.below,
    this.onTap,
    this.leading,
    this.isTopAligned = false,
    this.isBelowFullWidth = false,
  });

  final IconData icon;

  /// Shown in place of [icon] when the row needs more than a plain icon (the Queue's Shuffle
  /// row adds a badge).
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget? below;
  final VoidCallback? onTap;

  /// Lines the icon and the trailing part up with the title instead of centring them on the
  /// text, for rows whose subtitle runs several lines (design `.stg-media`).
  final bool isTopAligned;

  /// [below] spans the whole row (16 to 16, under the icon too) instead of the text column,
  /// with the icon centred on the text above it (design `.thm-row`: the colour theme tiles).
  final bool isBelowFullWidth;

  static const double _minHeight = 64;
  static const double _verticalPadding = 10;

  /// Design `.stg-media > .ms` and `.srow.col > .ms { margin-top: 2px }`.
  static const double _topAlignedIconOffset = 2;

  /// Design `.srow { gap: 16px }` before the chevron, switch or button.
  static const double _trailingGap = 16;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spansRow = isBelowFullWidth && below != null;
    final belowInText = spansRow ? null : below;
    final head = Row(
      crossAxisAlignment: belowInText == null && !isTopAligned
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            top: isTopAligned || belowInText != null ? _topAlignedIconOffset : 0,
          ),
          child: leading ?? Icon(icon, color: colors.onSurfaceVariant),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.appText.rowTitle.copyWith(color: colors.onSurface)),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
              if (belowInText != null) ...[const SizedBox(height: AppSpacing.md), belowInText],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: _trailingGap), trailing!],
      ],
    );
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: _verticalPadding),
        child: spansRow
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  head,
                  const SizedBox(height: AppSpacing.md),
                  below!,
                ],
              )
            : head,
      ),
    );
    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

/// A settings row with a switch; the whole row is the tap target (spec §2 "Switch").
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.isTopAligned = false,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  /// See [SettingsRow.isTopAligned].
  final bool isTopAligned;

  /// Material 3's switch track height; it sits in the middle of a 48 dp touch box.
  static const double _switchTrackHeight = 32;
  static const double _trackTopInTouchBox = (AppSizes.minTouchTarget - _switchTrackHeight) / 2;

  /// Design `.stg-media .switch { margin-top: 4px }`: the track starts 4 below the row's text top.
  static const double _topAlignedTrackTop = 4;

  @override
  Widget build(BuildContext context) {
    final toggle = Switch(value: value, onChanged: onChanged);
    return MergeSemantics(
      child: SettingsRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        isTopAligned: isTopAligned,
        onTap: () => onChanged(!value),
        trailing: isTopAligned
            ? Transform.translate(
                offset: const Offset(0, _topAlignedTrackTop - _trackTopInTouchBox),
                child: toggle,
              )
            : toggle,
      ),
    );
  }
}
