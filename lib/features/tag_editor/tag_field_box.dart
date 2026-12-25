import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/dashed_border.dart';
import '../../core/widgets/page_bar.dart';
import '../../core/widgets/whole_words.dart';
import '../../core/widgets/words_and_button.dart';
import 'tag_editor_style.dart';
import 'tag_field.dart';
import 'tag_rules.dart';

/// The lyrics field's least height (`.te-f textarea`).
const double _lyricsMinHeight = 128;

/// A field is 58 high with its text 17 from the box's edge (`.te-f input`: 56 inside a 1 wide
/// line). Material adds 4 at the sides for the gap around the label.
const double _fieldStart = 13;
const double _fieldTop = 19;
const double _fieldBottom = 17;

/// The small "Changed" mark in a field's label (`.te-ch`), sized up like the label.
class ChangedMark extends StatelessWidget {
  const ChangedMark({super.key});

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 16 / TagEditorText.floatingLabelScale),
    padding: const EdgeInsets.symmetric(horizontal: 6 / TagEditorText.floatingLabelScale),
    decoration: BoxDecoration(
      color: context.colors.secondaryContainer,
      borderRadius: BorderRadius.circular(6 / TagEditorText.floatingLabelScale),
    ),
    child: Text(
      AppLocalizations.of(context).tagEditorChanged,
      style: TagEditorText.changedMark.copyWith(color: context.colors.onSecondaryContainer),
    ),
  );
}

/// A field's label, with the Changed mark while changed. It sits on the field's line, which has
/// room for one line only, so it gets smaller when it is wider than the field.
class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label, {required this.isChanged});

  final String label;
  final bool isChanged;

  @override
  Widget build(BuildContext context) => WholeWords.oneLine(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: Text(label)),
        if (isChanged) ...[
          const SizedBox(width: 6 / TagEditorText.floatingLabelScale),
          const ChangedMark(),
        ],
      ],
    ),
  );
}

/// One outlined text field (`.te-f`): label with the Changed mark, the value, and the undo
/// button while changed. Keeps its text in step with [text] when the editor changes it (undo,
/// Remove, Split, Join) without moving the caret while the user types.
class TagTextField extends StatefulWidget {
  const TagTextField({
    super.key,
    required this.field,
    required this.label,
    required this.text,
    required this.hint,
    required this.isChanged,
    required this.hasError,
    required this.onChanged,
    required this.onRevert,
  });

  final TagField field;
  final String label;
  final String text;
  final String hint;
  final bool isChanged;
  final bool hasError;
  final ValueChanged<String> onChanged;
  final VoidCallback onRevert;

  @override
  State<TagTextField> createState() => _TagTextFieldState();
}

class _TagTextFieldState extends State<TagTextField> {
  late final TextEditingController _controller = TextEditingController(text: widget.text);
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(TagTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.text != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.text,
        selection: TextSelection.collapsed(offset: widget.text.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _revert() {
    widget.onRevert();
    _focus.requestFocus();
  }

  List<TextInputFormatter> get _formatters => switch (widget.field) {
    TagField.year => [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(yearDigitCount),
    ],
    TagField.trackNumber => [LengthLimitingTextInputFormatter(trackNumberMaxLength)],
    _ => const [],
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = AppLocalizations.of(context);
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(tagFieldRadius),
      borderSide: BorderSide(color: color, width: width),
    );
    final idleColor = widget.hasError ? colors.error : colors.outline;
    final focusColor = widget.hasError ? colors.error : colors.primary;
    final isLyrics = widget.field == TagField.lyrics;
    final valueStyle = isLyrics ? TagEditorText.lyricsValue : TagEditorText.fieldValue;
    final hint = Text(
      widget.hint,
      style: valueStyle.copyWith(color: colors.onSurfaceVariant, fontStyle: FontStyle.italic),
    );
    final field = TextField(
      controller: _controller,
      focusNode: _focus,
      onChanged: widget.onChanged,
      inputFormatters: _formatters,
      scrollPadding: pageFieldScrollPadding(context),
      // The track number has a "/", which a number pad may not have.
      keyboardType: widget.field == TagField.year
          ? TextInputType.number
          : isLyrics
          ? TextInputType.multiline
          : TextInputType.text,
      textInputAction: isLyrics ? TextInputAction.newline : TextInputAction.next,
      minLines: isLyrics ? 4 : 1,
      maxLines: isLyrics ? null : 1,
      textAlignVertical: isLyrics ? TextAlignVertical.top : null,
      autocorrect: false,
      enableSuggestions: false,
      style: valueStyle.copyWith(color: colors.onSurface),
      decoration: InputDecoration(
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: TagEditorText.fieldLabel.copyWith(color: colors.onSurfaceVariant),
        floatingLabelStyle: WidgetStateTextStyle.resolveWith(
          (states) => TagEditorText.fieldLabel.copyWith(
            color: states.contains(WidgetState.focused) && !widget.hasError
                ? colors.primary
                : colors.onSurfaceVariant,
          ),
        ),
        constraints: isLyrics ? const BoxConstraints(minHeight: _lyricsMinHeight) : null,
        label: _FieldLabel(widget.label, isChanged: widget.isChanged),
        hint: isLyrics ? hint : WholeWords.oneLine(child: hint),
        enabledBorder: border(idleColor, widget.hasError ? 2 : 1),
        focusedBorder: border(focusColor, 2),
        // A fixed end gap, so the text does not move when the undo button shows.
        contentPadding: const EdgeInsetsDirectional.fromSTEB(
          _fieldStart,
          _fieldTop,
          tagFieldEndGap,
          _fieldBottom,
        ),
      ),
    );
    return Stack(
      children: [
        field,
        if (widget.isChanged)
          PositionedDirectional(
            end: AppSpacing.xs,
            top: AppSpacing.xs,
            child: IconButton(
              onPressed: _revert,
              tooltip: l10n.tagEditorRevert(widget.label),
              icon: const Icon(AppIcons.undo),
            ),
          ),
      ],
    );
  }
}

/// An artist or genre field holding several names (`.te-box-chips`): "Artists · 2", a chip per
/// name, then [below] (the note and "Join into one name").
class TagNamesField extends StatelessWidget {
  const TagNamesField({
    super.key,
    required this.label,
    required this.names,
    required this.icon,
    required this.isChanged,
  });

  final String label;
  final List<String> names;
  final IconData icon;
  final bool isChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(tagFieldRadius),
      borderSide: BorderSide(color: colors.outline),
    );
    // The label sits on the outline, like the text fields' label (`.te-box-chips .te-l`).
    return InputDecorator(
      decoration: InputDecoration(
        floatingLabelBehavior: FloatingLabelBehavior.always,
        labelStyle: TagEditorText.fieldLabel.copyWith(color: colors.onSurfaceVariant),
        label: _FieldLabel(label, isChanged: isChanged),
        border: outline,
        enabledBorder: outline,
        contentPadding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      ),
      child: TagChips(names: names, icon: icon),
    );
  }
}

/// A tag that shows but can't be typed (`.te-ro`): a dashed box.
class TagReadOnlyField extends StatelessWidget {
  const TagReadOnlyField({super.key, required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: CustomPaint(
        painter: DashedBorderPainter(color: colors.outline, radius: tagFieldRadius, strokeWidth: 1),
        child: InputDecorator(
          decoration: InputDecoration(
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelStyle: TagEditorText.fieldLabel.copyWith(color: colors.onSurfaceVariant),
            // The dashed line runs behind the label, which covers it like the other fields' gap.
            label: ColoredBox(color: colors.surface, child: Text(label)),
            border: InputBorder.none,
            enabledBorder: const OutlineInputBorder(borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.fromLTRB(
              _fieldStart,
              _fieldTop,
              _fieldStart,
              _fieldBottom,
            ),
          ),
          child: Text(
            text,
            style: TagEditorText.fieldValue.copyWith(color: colors.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

/// Names as chips (`.te-chip`), with an optional icon each.
class TagChips extends StatelessWidget {
  const TagChips({super.key, required this.names, this.icon});

  final List<String> names;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final name in names)
          Container(
            constraints: const BoxConstraints(minHeight: AppSizes.chipHeight),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: AppRadii.chipRadius,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: colors.onSecondaryContainer),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    name,
                    style: TagEditorText.chip.copyWith(color: colors.onSecondaryContainer),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A suggestion box under a field (`.te-sugg`): icon, text, optional [extra] (chips, a note),
/// and a button named [actionLabel], below the text when it takes too much of the line. Always
/// stacks when [isColumn] (the split suggestions).
class TagSuggestion extends StatelessWidget {
  const TagSuggestion({
    super.key,
    required this.icon,
    required this.text,
    required this.action,
    required this.actionLabel,
    this.extra = const [],
    this.isColumn = false,
  });

  final IconData icon;
  final String text;
  final Widget action;
  final String actionLabel;
  final List<Widget> extra;
  final bool isColumn;

  /// Left and right inside the button together.
  static const double _actionPadding = 32;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final message = Text(text, style: textTheme.bodyMedium);
    final iconWidget = Icon(icon, color: colors.primary, size: 22);
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: isColumn
          ? const EdgeInsets.all(14)
          : const EdgeInsetsDirectional.fromSTEB(14, 10, AppSpacing.md, 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: isColumn
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    iconWidget,
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: message),
                  ],
                ),
                for (final widget in extra) ...[const SizedBox(height: 10), widget],
                const SizedBox(height: 10),
                action,
              ],
            )
          : WordsAndButton(
              words: Row(
                children: [
                  iconWidget,
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: message),
                ],
              ),
              button: action,
              buttonWidth:
                  textWidthIn(context, actionLabel, textTheme.labelLarge!) + _actionPadding,
            ),
    );
  }
}

/// A muted help line under a field (`.te-help`), or the red error line with its icon.
class TagHelpText extends StatelessWidget {
  const TagHelpText(this.text, {super.key, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = TagEditorText.help.copyWith(
      color: isError ? colors.error : colors.onSurfaceVariant,
      fontWeight: isError ? FontWeight.w600 : null,
    );
    final line = Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 6, AppSpacing.xs, 0),
      child: isError
          ? Row(
              children: [
                Icon(AppIcons.errorIcon, size: 16, color: colors.error),
                const SizedBox(width: 6),
                Expanded(child: Text(text, style: style)),
              ],
            )
          : Text(text, style: style),
    );
    return isError ? Semantics(liveRegion: true, child: line) : line;
  }
}
