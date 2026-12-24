import 'package:flutter/material.dart';

import '../core/l10n/app_localizations.dart';
import '../core/theme/app_dimensions.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/bottom_sheet_frame.dart';
import '../core/widgets/pill_button.dart';

/// "Discard your changes?" on Back from a page with unsaved changes, as in Edit tags. [text] says
/// what is not saved. True when the user discards.
Future<bool> askToDiscard(BuildContext context, {required String text}) async {
  final isDiscarding = await showAppBottomSheet<bool>(
    context: context,
    builder: (_) => _DiscardSheet(text: text),
  );
  return isDiscarding ?? false;
}

class _DiscardSheet extends StatelessWidget {
  const _DiscardSheet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BottomSheetFrame(
      title: l10n.ownProgressionDiscardTitle,
      footer: SheetActions(
        gap: AppSpacing.md,
        children: [
          PillButton(
            label: l10n.ownProgressionKeepEditing,
            style: PillButtonStyle.tonal,
            onPressed: () => Navigator.of(context).pop(false),
          ),
          PillButton(
            label: l10n.ownProgressionDiscard,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
        child: Text(
          text,
          style: context.appText.note.copyWith(color: context.colors.onSurfaceVariant),
        ),
      ),
    );
  }
}
