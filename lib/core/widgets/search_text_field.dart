import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_dimensions.dart';
import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'whole_words.dart';

/// The field's sizes (design `.sfield`): 56 high, the icon 16 from the start and 8 before the
/// text, the × button 4 from the end; text 400 16.
const double _fieldHeight = 56;
const double _fieldLineHeight = 20;
const double _fieldClearIconSize = 20;

/// The 56 high pill search field (spec §2 "Search field") with a clear × once text is
/// typed: Search's own, and the ones in a filter button's list, in Pick labels and in the tag
/// pickers. The × also puts the cursor back and opens the keyboard, ready for other words.
class SearchTextField extends StatefulWidget {
  const SearchTextField({
    super.key,
    required this.controller,
    this.focusNode,
    this.canFocus = true,
    required this.label,
    required this.hint,
    required this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool canFocus;

  /// For TalkBack.
  final String label;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback? onSubmitted;

  @override
  State<SearchTextField> createState() => _SearchTextFieldState();
}

class _SearchTextFieldState extends State<SearchTextField> {
  /// For a page that gives no focus node of its own.
  final FocusNode _ownFocus = FocusNode();

  FocusNode get _focus => widget.focusNode ?? _ownFocus;

  @override
  void dispose() {
    _ownFocus.dispose();
    super.dispose();
  }

  void _clear() {
    widget.controller.clear();
    widget.onChanged('');
    if (_focus.hasFocus) {
      // Back closes the keyboard but leaves the focus, and asking for it again would not open it.
      _focus.context!.findAncestorStateOfType<EditableTextState>()!.requestKeyboard();
    } else {
      _focus.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    const pill = OutlineInputBorder(borderRadius: AppRadii.pillRadius, borderSide: BorderSide.none);
    final textStyle = context.appText.searchField.copyWith(color: colors.onSurface);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.listSide),
      child: Semantics(
        label: widget.label,
        child: TextField(
          controller: widget.controller,
          focusNode: _focus,
          canRequestFocus: widget.canFocus,
          onChanged: widget.onChanged,
          onSubmitted: (_) => widget.onSubmitted?.call(),
          textInputAction: TextInputAction.search,
          style: textStyle,
          decoration: InputDecoration(
            // Smaller when it is wider than the field: a field of two lines would jump back to one
            // at the first letter typed.
            hint: Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSpacing.lg),
              child: WholeWords.oneLine(
                child: Text(widget.hint, style: textStyle.copyWith(color: colors.onSurfaceVariant)),
              ),
            ),
            filled: true,
            fillColor: colors.surfaceContainerHigh,
            contentPadding: const EdgeInsets.symmetric(
              vertical: (_fieldHeight - _fieldLineHeight) / 2,
            ),
            prefixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.lg, end: AppSpacing.sm),
              child: Icon(AppIcons.search, color: colors.onSurfaceVariant),
            ),
            prefixIconConstraints: const BoxConstraints(),
            suffixIconConstraints: const BoxConstraints(),
            suffixIcon: ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, value, _) => value.text.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsetsDirectional.only(end: AppSpacing.xs),
                      child: IconButton(
                        tooltip: l10n.searchClearField,
                        onPressed: _clear,
                        icon: Icon(
                          AppIcons.close,
                          size: _fieldClearIconSize,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
            ),
            border: pill,
            enabledBorder: pill,
            focusedBorder: OutlineInputBorder(
              borderRadius: AppRadii.pillRadius,
              borderSide: BorderSide(color: colors.primary, width: 2),
            ),
          ),
        ),
      ),
    );
  }
}
