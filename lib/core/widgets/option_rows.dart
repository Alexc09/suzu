import 'package:flutter/material.dart';

import '../theme/app_dimensions.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import '../theme/app_typography.dart';
import 'keeps_its_room.dart';
import 'whole_words.dart';

/// A list of [OptionRow]s (design tonal-cards.css "Icon tiles"): no card and no lines, 8 from the
/// sides, rows 2 apart.
class OptionList extends StatelessWidget {
  const OptionList({super.key, required this.children, this.top = 0, this.bottom = AppSpacing.lg});

  final List<Widget> children;

  /// Space above and below the list.
  final double top;
  final double bottom;

  static const double side = 8;
  static const double _rowGap = 2;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(side, top, side, bottom),
    child: Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: _rowGap,
        children: children,
      ),
    ),
  );
}

/// The coloured square behind a row's icon. Colours and size reach the icon through [IconTheme].
class OptionIconTile extends StatelessWidget {
  const OptionIconTile({super.key, required this.child, this.isPicked = false});

  final Widget child;
  final bool isPicked;

  static const double size = 40;
  static const double _radius = 13;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isPicked ? 1 : 0),
      duration: OptionRow.colorChangeOf(context),
      builder: (context, picked, icon) => Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Color.lerp(colors.secondaryContainer, colors.primary, picked),
          borderRadius: BorderRadius.circular(_radius),
        ),
        child: IconTheme.merge(
          data: IconThemeData(
            color: Color.lerp(colors.onSecondaryContainer, colors.onPrimary, picked),
          ),
          child: icon!,
        ),
      ),
      child: child,
    );
  }
}

/// One row of an [OptionList]: the icon in its tile, a title and optional subtitle, and an optional
/// trailing part (chevron, switch, radio). [below] sits under the title, for choice buttons.
class OptionRow extends StatelessWidget {
  const OptionRow({
    super.key,
    this.icon,
    this.tileChild,
    this.mark,
    required this.title,
    this.spokenTitle,
    this.titleLocale,
    this.subtitle,
    this.subtitleSpan,
    this.subtitleRoomFor = const [],
    this.trailing,
    this.below,
    this.onTap,
    this.isChoice = false,
    this.isPicked = false,
    this.isTitleStrong = false,
    this.isDimmed = false,
    this.isAction = false,
    this.isTopAligned = false,
    this.isOneLine = false,
    this.minHeight = defaultMinHeight,
  });

  final IconData? icon;

  /// Shown in the tile in place of [icon] (the Shuffle icon with its badge).
  final Widget? tileChild;

  /// A round mark or tick box in front. It is no icon, so it gets no tile.
  final Widget? mark;
  final String title;

  /// For the screen reader, in place of [title].
  final String? spokenTitle;

  /// The title's language, for the screen reader (a language's own name).
  final Locale? titleLocale;
  final String? subtitle;

  /// In place of [subtitle], when a part of it has another colour.
  final InlineSpan? subtitleSpan;

  /// Other texts the subtitle can change to: the row is always high enough for each of them.
  final List<String> subtitleRoomFor;
  final Widget? trailing;
  final Widget? below;
  final VoidCallback? onTap;

  /// The row is a switch, a radio or a tick box, or its parent tells what it is: the screen reader
  /// must not call it a button too.
  final bool isChoice;

  /// The one choice of a list. Never for rows with a switch, a tick box or a pin: several of
  /// those can be on.
  final bool isPicked;

  /// A bold title without the picked look, for a list where several rows can be on.
  final bool isTitleStrong;

  /// Title and tile at half strength, for a row that can't be picked.
  final bool isDimmed;

  /// A row that does something to its list, like "Show all 12": the title in `primary` (design
  /// `.stg-more`, `.stg-add`).
  final bool isAction;

  /// Lines the icon and the trailing part up with the title instead of centring them on the
  /// text, for rows whose subtitle runs several lines (design `.stg-media`).
  final bool isTopAligned;

  /// Title and subtitle on one line each with "…", for rows of songs (design `.pm-pick`).
  final bool isOneLine;
  final double minHeight;

  static const double defaultMinHeight = 64;
  static const BorderRadius borderRadius = BorderRadius.all(Radius.circular(20));
  static const EdgeInsets padding = EdgeInsets.symmetric(horizontal: 12, vertical: 8);
  static const double gap = 14;
  static const double _pickedOpacity = 0.1;
  static const double _dimmedOpacity = 0.5;

  static Duration colorChangeOf(BuildContext context) =>
      AppMotion.isReduced(context) ? Duration.zero : AppMotion.optionColorChange;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final below = this.below;
    final strength = isDimmed ? _dimmedOpacity : 1.0;
    final maxLines = isOneLine ? 1 : null;
    final overflow = isOneLine ? TextOverflow.ellipsis : null;
    final tileChild = this.tileChild ?? (icon == null ? null : Icon(icon));
    final leading =
        mark ?? (tileChild == null ? null : OptionIconTile(isPicked: isPicked, child: tileChild));
    final subtitleSpan =
        this.subtitleSpan ?? (subtitle?.isEmpty ?? true ? null : TextSpan(text: subtitle));
    final head = Row(
      crossAxisAlignment: below != null || isTopAligned
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        if (leading != null) ...[
          Opacity(opacity: strength, child: leading),
          const SizedBox(width: gap),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WholeWords(
                isOn: !isOneLine,
                child: Text(
                  title,
                  semanticsLabel: spokenTitle,
                  locale: titleLocale,
                  maxLines: maxLines,
                  overflow: overflow,
                  style: context.appText.rowTitle.copyWith(
                    color: (isAction ? colors.primary : colors.onSurface).withValues(
                      alpha: strength,
                    ),
                    fontWeight: isPicked || isTitleStrong
                        ? AppFontWeights.semiBoldPlus
                        : isAction
                        ? FontWeight.w600
                        : null,
                  ),
                ),
              ),
              if (subtitleSpan != null) ...[
                const SizedBox(height: 2),
                WholeWords(
                  isOn: !isOneLine,
                  child: Stack(
                    children: [
                      for (final text in subtitleRoomFor)
                        KeepsItsRoom(
                          isVisible: false,
                          child: Text(text, style: context.appText.rowSubtitle),
                        ),
                      Text.rich(
                        subtitleSpan,
                        maxLines: maxLines,
                        overflow: overflow,
                        style: context.appText.rowSubtitle.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
              if (below != null) ...[const SizedBox(height: AppSpacing.md), below],
            ],
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: gap), trailing!],
      ],
    );
    return AnimatedContainer(
      duration: colorChangeOf(context),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: isPicked ? _pickedOpacity : 0),
        borderRadius: borderRadius,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          // The row's title and subtitle are read at the row, not with what is above the list.
          child: Semantics(
            container: onTap == null,
            button: onTap != null && !isChoice ? true : null,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: minHeight),
              child: Padding(padding: padding, child: head),
            ),
          ),
        ),
      ),
    );
  }
}

/// One choice of a [RadioGroup], with the radio at the end.
class OptionRadioRow<T> extends StatelessWidget {
  const OptionRadioRow({
    super.key,
    required this.value,
    required this.isPicked,
    required this.title,
    required this.onPicked,
    this.icon,
    this.tileChild,
    this.subtitle,
    this.subtitleRoomFor = const [],
    this.titleLocale,
    this.onDisabledTap,
  });

  final T value;
  final bool isPicked;
  final String title;
  final Locale? titleLocale;
  final String? subtitle;

  /// See [OptionRow.subtitleRoomFor].
  final List<String> subtitleRoomFor;
  final IconData? icon;
  final Widget? tileChild;

  /// Null: the row can't be picked.
  final ValueChanged<T>? onPicked;

  /// A tap on a row that can't be picked, to say why.
  final VoidCallback? onDisabledTap;

  @override
  Widget build(BuildContext context) {
    final onPicked = this.onPicked;
    return MergeSemantics(
      child: OptionRow(
        icon: icon,
        tileChild: tileChild,
        title: title,
        titleLocale: titleLocale,
        subtitle: subtitle,
        subtitleRoomFor: subtitleRoomFor,
        isPicked: isPicked,
        isDimmed: onPicked == null,
        isChoice: true,
        onTap: onPicked == null ? onDisabledTap : () => onPicked(value),
        trailing: Radio<T>(
          value: value,
          enabled: onPicked != null,
          visualDensity: const VisualDensity(
            horizontal: VisualDensity.minimumDensity,
            vertical: VisualDensity.minimumDensity,
          ),
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );
  }
}
