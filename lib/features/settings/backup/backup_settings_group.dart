import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/settings_group.dart';
import 'backup_page.dart';
import 'backup_view_model.dart';
import 'restore_page.dart';

/// Settings › Backup group (design `set-backup`, `set-restore`). After a failed backup the
/// first row says so (design `addRows`).
class BackupSettingsGroup extends ConsumerWidget {
  const BackupSettingsGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = context.colors;
    final hasFailed = ref.watch(
      backupViewModelProvider.select((state) => state.hasLastBackupFailed),
    );
    final chevron = Icon(AppIcons.chevronRight, color: colors.onSurfaceVariant);
    void open(Widget page) => Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
    return SettingsGroup(
      label: l10n.backupSettingsGroup,
      children: [
        SettingsRow(
          icon: hasFailed ? AppIcons.errorIcon : AppIcons.backup,
          title: l10n.backupSettingsRowTitle,
          subtitle: hasFailed ? l10n.backupSettingsRowFailed : l10n.backupSettingsRowSubtitle,
          trailing: chevron,
          onTap: () => open(const BackupPage()),
        ),
        SettingsRow(
          icon: AppIcons.settingsBackupRestore,
          title: l10n.backupRestoreRowTitle,
          trailing: chevron,
          onTap: () => open(const RestorePage()),
        ),
      ],
    );
  }
}
