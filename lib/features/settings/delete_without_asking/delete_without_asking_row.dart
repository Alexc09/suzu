import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/settings_group.dart';
import '../../../core/widgets/undo_snackbar.dart';
import 'delete_without_asking_view_model.dart';

/// "Delete without asking" (Settings › Library). It needs Android's "Media management": switching
/// it on without that opens Android's page, and the row says so when the user comes back having
/// allowed it. Switching it off changes only Suzu, which then asks by itself. Hidden before
/// Android 12.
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
    final isJustAllowed = await ref.read(deleteWithoutAskingProvider.notifier).refresh();
    if (!isJustAllowed || !mounted) return;
    showAppSnackBar(
      context,
      message: AppLocalizations.of(context).settingsDeleteWithoutAskingTurnedOn,
    );
  }

  Future<void> _onChanged(bool isOn) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(deleteWithoutAskingProvider.notifier);
    if (!isOn) return viewModel.switchOff();
    final isDone = await viewModel.switchOn();
    if (!isDone && mounted) {
      showAppSnackBar(context, message: l10n.settingsDeleteWithoutAskingOpenFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(deleteWithoutAskingProvider);
    if (state == null || state == DeleteWithoutAskingState.notAvailable) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return SettingsSwitchRow(
      icon: AppIcons.autoDelete,
      // The subtitle runs 3–4 lines, so the icon and switch line up with the title.
      isTopAligned: true,
      title: l10n.settingsDeleteWithoutAsking,
      subtitle: switch (state) {
        DeleteWithoutAskingState.on => l10n.settingsDeleteWithoutAskingOnSubtitle,
        DeleteWithoutAskingState.suzuAsks => l10n.settingsDeleteWithoutAskingSuzuAsksSubtitle,
        _ => l10n.settingsDeleteWithoutAskingOffSubtitle,
      },
      value: state == DeleteWithoutAskingState.on,
      onChanged: _onChanged,
    );
  }
}
