import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';

/// "Delete “Title”?": Suzu's own question before a delete, for when Android would not ask
/// ("Media management" is on) but the user switched Delete without asking off. Closes with true
/// on Delete.
class DeleteConfirmSheet extends StatelessWidget {
  const DeleteConfirmSheet({super.key, required this.songCount, this.title});

  final int songCount;

  /// The song's title when it is one song.
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: switch (title) {
        final title? when songCount == 1 => l10n.deleteConfirmTitleOne(title),
        _ => l10n.deleteConfirmTitleMany(songCount),
      },
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.deleteConfirmCancel,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PillButton(
            label: l10n.selectionDelete,
            icon: AppIcons.delete,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Text(
          l10n.deleteConfirmBody(songCount),
          style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ),
    );
  }
}
