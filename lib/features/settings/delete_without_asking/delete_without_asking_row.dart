import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import '../../../platform/song_trash_service.dart';
import 'delete_without_asking_view_model.dart';

/// "Delete without asking" (Settings › Library): a switch that shows whether Android's
/// "Media management" is on for the app. Only Android can turn it on or off, so a tap opens
/// its page; the switch is read again when the user comes back, with a message when the user
/// turned it on or off there. Hidden before Android 12.
class DeleteWithoutAskingRow extends ConsumerStatefulWidget {
  const DeleteWithoutAskingRow({super.key});

  @override
  ConsumerState<DeleteWithoutAskingRow> createState() => _DeleteWithoutAskingRowState();
}

class _DeleteWithoutAskingRowState extends ConsumerState<DeleteWithoutAskingRow> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(onResume: _refresh);

  @override
  void initState() {
    super.initState();
    _lifecycle; // Starts listening.
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final switchedTo = await ref.read(deleteWithoutAskingProvider.notifier).refresh();
    if (switchedTo == null || !mounted) return;
    final l10n = AppLocalizations.of(context);
    showAppSnackBar(
      context,
      message: switchedTo == MediaManagementAccess.on
          ? l10n.settingsDeleteWithoutAskingTurnedOn
          : l10n.settingsDeleteWithoutAskingTurnedOff,
    );
  }

  Future<void> _openSettings() async {
    final l10n = AppLocalizations.of(context);
    final isOpened = await ref.read(deleteWithoutAskingProvider.notifier).openSettings();
    if (!isOpened && mounted) {
      showAppSnackBar(context, message: l10n.settingsDeleteWithoutAskingOpenFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final access = ref.watch(deleteWithoutAskingProvider);
    if (access == null || access == MediaManagementAccess.notAvailable) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final isOn = access == MediaManagementAccess.on;
    return SettingsSwitchRow(
      icon: AppIcons.autoDelete,
      // The subtitle runs 3–4 lines, so the icon and switch line up with the title.
      isTopAligned: true,
      title: l10n.settingsDeleteWithoutAsking,
      subtitle: isOn
          ? l10n.settingsDeleteWithoutAskingOnSubtitle
          : l10n.settingsDeleteWithoutAskingOffSubtitle,
      value: isOn,
      onChanged: (_) => _openSettings(),
    );
  }
}
