import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:music_player/core/widgets/option_rows.dart';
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

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final headingStyle = context.appText.groupLabel.copyWith(color: colors.primary);
    return Column(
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
        OptionList(children: rows),
      ],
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
  static const double _offOpacity = 0.5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wording = SmartWording(l10n);
    final sub = isOff
        ? l10n.smartFieldOffAi
        : isInUse
        ? l10n.smartFieldInUse
        : l10n.smartFieldSub(field.name);
    return Semantics(
      button: isOff ? null : true,
      enabled: !isOff,
      child: Opacity(
        opacity: isOff ? _offOpacity : 1,
        child: OptionRow(
          icon: smartFieldIcon(field),
          title: wording.fieldName(field),
          subtitle: sub,
          onTap: isOff ? null : () => Navigator.of(context).pop(field),
        ),
      ),
    );
  }
}
