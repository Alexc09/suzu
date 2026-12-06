import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/settings/ai_enabled.dart';
import '../../../core/theme/app_dimensions.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/bottom_sheet_frame.dart';
import '../../../data/smart_playlist_providers.dart';
import 'smart_widgets.dart';
import 'smart_wording.dart';

/// Opens "Add a rule" (design `tonal-rules.js` `openAdd`) and returns the field picked, or null.
/// A field in [usedFields] says "In use · tap to change": the builder then changes that rule
/// instead of adding a second one.
Future<SmartField?> showAddRuleSheet(BuildContext context, {required Set<SmartField> usedFields}) =>
    showAppBottomSheet<SmartField>(
      context: context,
      builder: (_) => AddRuleSheet(usedFields: usedFields),
    );

class AddRuleSheet extends ConsumerWidget {
  const AddRuleSheet({super.key, required this.usedFields});

  final Set<SmartField> usedFields;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isAiOn = ref.watch(aiEnabledProvider);
    Widget row(SmartField field) =>
        _FieldRow(field: field, isOff: field.ai && !isAiOn, isInUse: usedFields.contains(field));
    return BottomSheetFrame(
      title: l10n.smartAddRule,
      subtitle: l10n.smartAddRuleSubtitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _FieldGroup(
            title: l10n.smartGroupAi,
            isAi: true,
            note: isAiOn ? null : l10n.smartAiOffGroupNote,
            rows: [
              for (final field in SmartField.values)
                if (field.ai) row(field),
            ],
          ),
          _FieldGroup(
            title: l10n.smartGroupFiles,
            rows: [
              for (final field in SmartField.values)
                if (!field.ai) row(field),
            ],
          ),
        ],
      ),
    );
  }
}

/// A card of field rows with its heading inside (design `.sgroup.sp-fields`: page background,
/// 4 above, 16 below, radius 16; `.sgroup-h` 12 20 8, 650 13 primary).
class _FieldGroup extends StatelessWidget {
  const _FieldGroup({required this.title, required this.rows, this.isAi = false, this.note});

  final String title;
  final List<Widget> rows;
  final bool isAi;

  /// "AI features are off …", under the heading.
  final String? note;

  static const EdgeInsets _margin = EdgeInsets.fromLTRB(
    AppSpacing.listSide,
    AppSpacing.xs,
    AppSpacing.listSide,
    AppSpacing.lg,
  );
  static const EdgeInsets _headingPadding = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    AppSpacing.md,
    AppSpacing.textSide,
    AppSpacing.sm,
  );

  /// `.sp-aioff-g { margin: 0 20px 8px }`.
  static const EdgeInsets _noteMargin = EdgeInsets.fromLTRB(
    AppSpacing.textSide,
    0,
    AppSpacing.textSide,
    AppSpacing.sm,
  );
  static const double _headingIconSize = 16;
  static const double _headingIconGap = 6;
  static const double _dividerOpacity = 0.55;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final headingStyle = context.appText.groupLabel.copyWith(color: colors.primary);
    final divider = Divider(
      height: 1,
      thickness: 1,
      color: colors.outlineVariant.withValues(alpha: _dividerOpacity),
    );
    return Container(
      margin: _margin,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: colors.surface, borderRadius: AppRadii.cardRadius),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: _headingPadding,
              child: Semantics(
                header: true,
                child: Row(
                  children: [
                    if (isAi) ...[
                      Icon(
                        AppIcons.autoAwesome,
                        size: _headingIconSize,
                        fill: 1,
                        color: colors.primary,
                      ),
                      const SizedBox(width: _headingIconGap),
                    ],
                    Flexible(child: Text(title, style: headingStyle)),
                  ],
                ),
              ),
            ),
            if (note != null) InfoLine(text: note!, margin: _noteMargin),
            for (final (index, row) in rows.indexed) ...[if (index > 0) divider, row],
          ],
        ),
      ),
    );
  }
}

/// One field (design `.srow.sp-field`): icon, name, and its sub-line; dimmed and not tappable
/// while it needs the AI features and they are off.
class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.field, required this.isOff, required this.isInUse});

  final SmartField field;
  final bool isOff;
  final bool isInUse;

  /// `.srow`: min 64, padding 10 16, gap 16.
  static const double _minHeight = 64;
  static const EdgeInsets _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.listSide,
    vertical: 10,
  );
  static const double _offOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final text = context.appText;
    final wording = SmartWording(l10n);
    final sub = isOff
        ? l10n.smartFieldOffAi
        : isInUse
        ? l10n.smartFieldInUse
        : l10n.smartFieldSub(field.name);
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _minHeight),
      child: Padding(
        padding: _padding,
        child: Row(
          children: [
            Icon(smartFieldIcon(field), color: colors.onSurfaceVariant),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    wording.fieldName(field),
                    style: text.rowTitle.copyWith(color: colors.onSurface),
                  ),
                  const SizedBox(height: 2),
                  Text(sub, style: text.rowSubtitle.copyWith(color: colors.onSurfaceVariant)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (isOff) {
      return Semantics(
        enabled: false,
        child: Opacity(opacity: _offOpacity, child: content),
      );
    }
    return Semantics(
      button: true,
      child: InkWell(onTap: () => Navigator.of(context).pop(field), child: content),
    );
  }
}
