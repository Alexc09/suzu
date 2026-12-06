import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/app_localizations.dart';
import '../../core/theme/app_dimensions.dart';
import '../../core/theme/app_icons.dart';
import '../../core/widgets/bottom_sheet_frame.dart';
import '../../core/widgets/pill_button.dart';
import 'settings_ports.dart';
import 'settings_parts.dart';

/// Opens "Free and open source" (design `openSource`, tonal-settings.js:278-285), from the
/// "Open source (GPL-3.0)" rows of Settings and About.
Future<void> showOpenSourceSheet(BuildContext context) =>
    showAppBottomSheet<void>(context: context, builder: (_) => const OpenSourceSheet());

/// The licence in two facts, Close and "Open the code". "Open the code" shows only once a public
/// repository link exists ([openSourceCodeProvider]).
class OpenSourceSheet extends ConsumerWidget {
  const OpenSourceSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final openCode = ref.watch(openSourceCodeProvider);
    return BottomSheetFrame(
      title: l10n.aboutSourceSheetTitle,
      subtitle: l10n.aboutSourceSheetSubtitle,
      footer: SheetActions(gap: AppSpacing.md, children: [
            PillButton(
              label: l10n.aboutSourceClose,
              style: PillButtonStyle.tonal,
              onPressed: () => Navigator.of(context).pop(),
            ),
            if (openCode != null)
              PillButton(
                label: l10n.aboutSourceOpenCode,
                icon: AppIcons.openInNew,
                onPressed: () {
                  Navigator.of(context).pop();
                  openCode();
                },
              ),
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsInfoCard(
            facts: [
              (
                icon: AppIcons.visibility,
                title: l10n.aboutSourceFactRead,
                text: l10n.aboutSourceFactReadText,
              ),
              (
                icon: AppIcons.forkRight,
                title: l10n.aboutSourceFactShare,
                text: l10n.aboutSourceFactShareText,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
