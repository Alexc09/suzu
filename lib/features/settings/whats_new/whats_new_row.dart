import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/settings_group.dart';
import 'whats_new.dart';
import 'whats_new_page.dart';

/// Settings › About › "What's new" (design `set-whatsnew`), with the newest version as subtitle.
class WhatsNewRow extends ConsumerWidget {
  const WhatsNewRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final newest = ref.watch(whatsNewProvider).value?.firstOrNull;
    return SettingsRow(
      icon: AppIcons.newReleases,
      title: l10n.whatsNewTitle,
      subtitle: newest == null ? null : l10n.whatsNewRowSubtitle(newest.version),
      trailing: Icon(AppIcons.chevronRight, color: context.colors.onSurfaceVariant),
      onTap: () => Navigator.of(
        context,
        rootNavigator: true,
      ).push(MaterialPageRoute<void>(builder: (_) => const WhatsNewPage())),
    );
  }
}
