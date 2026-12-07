import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';

/// The field's sizes (design `.sfield`): 56 high, the icon 16 from the start and 8 before the
/// text, the × button 4 from the end; text 400 16.
const double _fieldHeight = 56;
const double _fieldLineHeight = 20;
const double _fieldClearIconSize = 20;

/// The 56 high pill search field (spec §2 "Search field") with a clear × once text is
/// typed: Search's own, and the one in a filter button's list.
class SearchTextField extends StatelessWidget {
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

  void _clear() {
    controller.clear();
    onChanged('');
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
        label: label,
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          canRequestFocus: canFocus,
          onChanged: onChanged,
          onSubmitted: (_) => onSubmitted?.call(),
          textInputAction: TextInputAction.search,
          style: textStyle,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: textStyle.copyWith(color: colors.onSurfaceVariant),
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
              valueListenable: controller,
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
