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
        OptionRow(
          icon: AppIcons.backup,
          title: l10n.backupSettingsRowTitle,
          subtitle: l10n.backupSettingsRowSubtitle,
          subtitleSpan: hasFailed ? _failedLine(context, l10n.backupSettingsRowFailed) : null,
          trailing: chevron,
          onTap: () => open(const BackupPage()),
        ),
        OptionRow(
          icon: AppIcons.settingsBackupRestore,
          title: l10n.backupRestoreRowTitle,
          trailing: chevron,
          onTap: () => open(const RestorePage()),
        ),
      ],
    );
  }

  /// Design `.stg-errline`: a small error sign and the words, 600, in the error colour.
  static InlineSpan _failedLine(BuildContext context, String text) {
    final color = context.colors.error;
    return TextSpan(
      style: TextStyle(color: color, fontWeight: FontWeight.w600),
      children: [
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 4),
            child: Icon(AppIcons.errorIcon, size: 16, color: color),
          ),
        ),
        TextSpan(text: text),
      ],
    );
  }
}
